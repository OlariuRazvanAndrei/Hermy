"""The two providers' wire formats, with httpx.post replaced by canned responses (no network)."""

import json

import httpx
import pytest

from services import ai
from services.ai import AiError, ClaudeClient, GeminiClient, Tool, Turn

TOOL = Tool("save_checkin", "Bifează.", {"type": "object", "properties": {"goal_id": {"type": "string"}}})


def fake_post(monkeypatch: pytest.MonkeyPatch, responses: list[dict], status: int = 200) -> list[dict]:
    """Returns the bodies we sent, so a test can check what the provider received."""
    sent: list[dict] = []

    def post(url, headers, json, timeout):
        sent.append(json)
        return httpx.Response(status, json=responses[len(sent) - 1], request=httpx.Request("POST", url))

    monkeypatch.setattr(ai.httpx, "post", post)
    return sent


def test_gemini_tool_loop(monkeypatch):
    call = {"functionCall": {"name": "save_checkin", "args": {"goal_id": "1"}, "id": "c1"}, "thoughtSignature": "s"}
    sent = fake_post(monkeypatch, [
        {"candidates": [{"content": {"role": "model", "parts": [call]}}]},
        {"candidates": [{"content": {"role": "model", "parts": [{"text": "gând", "thought": True},
                                                                  {"text": "[happy] Bifat!"}]}}]},
    ])
    ran = []
    answer = GeminiClient("key", "m").run_with_tools(
        "sys", [Turn("user", "salut"), Turn("assistant", "hei")], "am fost", [TOOL],
        lambda name, args: ran.append((name, args)) or {"ok": True},
    )
    assert answer == "[happy] Bifat!"
    assert ran == [("save_checkin", {"goal_id": "1"})]
    second = sent[1]["contents"]
    assert [c["role"] for c in second] == ["user", "model", "user", "model", "user"]
    assert second[3]["parts"][0] == call  # the signature goes back untouched
    assert second[4]["parts"][0]["functionResponse"] == {"name": "save_checkin", "response": {"ok": True}, "id": "c1"}


def test_claude_tool_loop(monkeypatch):
    use = {"type": "tool_use", "id": "t1", "name": "save_checkin", "input": {"goal_id": "1"}}
    sent = fake_post(monkeypatch, [
        {"content": [use], "stop_reason": "tool_use"},
        {"content": [{"type": "text", "text": "[happy] Bifat!"}], "stop_reason": "end_turn"},
    ])
    answer = ClaudeClient("key", "m").run_with_tools("sys", [], "am fost", [TOOL], lambda name, args: {"ok": True})
    assert answer == "[happy] Bifat!"
    result = sent[1]["messages"][-1]["content"][0]
    assert result["tool_use_id"] == "t1" and json.loads(result["content"]) == {"ok": True}
    assert sent[0]["tools"][0]["input_schema"] == TOOL.parameters


def test_json_answers_and_errors(monkeypatch):
    fake_post(monkeypatch, [{"content": [{"type": "text", "text": '```json\n{"title": "Sală"}\n```'}]}])
    assert ClaudeClient("k", "m").complete_json("sys", "sală") == {"title": "Sală"}

    fake_post(monkeypatch, [{"error": "quota"}], status=429)
    with pytest.raises(AiError):
        GeminiClient("k", "m").complete_json("sys", "sală")

    fake_post(monkeypatch, [{"promptFeedback": {"blockReason": "SAFETY"}}])
    with pytest.raises(AiError):
        GeminiClient("k", "m").complete_json("sys", "sală")


def test_get_ai_reads_the_environment(monkeypatch):
    for provider, expected in [("claude", ClaudeClient), ("gemini", GeminiClient)]:
        ai.get_ai.cache_clear()
        monkeypatch.setenv("AI_API_KEY", "k")
        monkeypatch.setenv("AI_PROVIDER", provider)
        assert isinstance(ai.get_ai(), expected)
    ai.get_ai.cache_clear()
    monkeypatch.delenv("AI_API_KEY")
    assert ai.get_ai() is None
    ai.get_ai.cache_clear()


GEMINI_TEXT = {"candidates": [{"content": {"role": "model", "parts": [{"text": "[happy] Salut!"}]}}]}


def test_gemini_3_thinks_little_and_older_models_get_no_thinking_field(monkeypatch):
    sent = fake_post(monkeypatch, [GEMINI_TEXT, GEMINI_TEXT])
    GeminiClient("k", "gemini-3.5-flash").run_with_tools("sys", [], "salut", [TOOL], lambda name, args: {})
    GeminiClient("k", "gemini-2.5-flash").run_with_tools("sys", [], "salut", [TOOL], lambda name, args: {})
    assert sent[0]["generationConfig"]["thinkingConfig"] == {"thinkingLevel": ai.GEMINI_THINKING_LEVEL}
    assert "thinkingConfig" not in sent[1]["generationConfig"]


def timing_out_post(monkeypatch: pytest.MonkeyPatch, timeouts: int) -> list[float]:
    """httpx.post that times out `timeouts` times, then answers. Returns the timeout given to each call."""
    timeouts_given: list[float] = []

    def post(url, headers, json, timeout):
        timeouts_given.append(timeout)
        if len(timeouts_given) <= timeouts:
            raise httpx.ReadTimeout("The read operation timed out")
        return httpx.Response(200, json=GEMINI_TEXT, request=httpx.Request("POST", url))

    monkeypatch.setattr(ai.httpx, "post", post)
    return timeouts_given


def test_a_timeout_is_retried_once(monkeypatch):
    timeouts_given = timing_out_post(monkeypatch, timeouts=1)
    answer = GeminiClient("k", "m").run_with_tools("sys", [], "salut", [TOOL], lambda name, args: {})
    assert answer == "[happy] Salut!" and len(timeouts_given) == 2

    timeouts_given = timing_out_post(monkeypatch, timeouts=2)
    with pytest.raises(AiError, match="timed out twice"):
        GeminiClient("k", "m").run_with_tools("sys", [], "salut", [TOOL], lambda name, args: {})
    assert len(timeouts_given) == 2


def test_no_call_starts_past_the_total_budget(monkeypatch):
    call = {"candidates": [{"content": {"role": "model", "parts": [{"functionCall": {"name": "save_checkin"}}]}}]}
    timeouts_given: list[float] = []

    def post(url, headers, json, timeout):
        timeouts_given.append(timeout)
        return httpx.Response(200, json=call, request=httpx.Request("POST", url))

    monkeypatch.setattr(ai.httpx, "post", post)
    # Deadline at 50 s. The first call starts at 40 s, so it gets only the 10 s left;
    # the second round would start at 46 s, with less than MIN_CALL_SECONDS left.
    clock = iter([0.0, ai.TOTAL_TIMEOUT_SECONDS - 10, ai.TOTAL_TIMEOUT_SECONDS - 4])
    monkeypatch.setattr(ai.time, "monotonic", lambda: next(clock))
    with pytest.raises(AiError, match="out of time"):
        GeminiClient("k", "m").run_with_tools("sys", [], "salut", [TOOL], lambda name, args: {"ok": True})
    assert timeouts_given == [10]
