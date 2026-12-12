"""/chat and /chat/goal-draft with a fake AI: no network, no keys.

The fake plays a script: the tool calls it should make, then its final answer.
"""

from pathlib import Path
from typing import Any

import pytest

from main import app
from services.ai import AiError, get_ai
from services.chat import split_state
from services.dates import today_romania
from services.mascot import MASCOT_NAME, chat_system_prompt

TODAY = today_romania().isoformat()
GYM = {"title": "Sala", "type": "activity", "minutes": 90, "target": 3, "unit": "sesiuni", "start_date": TODAY}


class FakeAi:
    def __init__(self, calls: list[tuple[str, dict]] | None = None, answer: str = "[happy] Bravo!",
                 draft: dict | None = None, fail: bool = False) -> None:
        self.calls = calls or []
        self.answer = answer
        self.draft = draft or {}
        self.fail = fail
        self.tool_results: list[dict[str, Any]] = []
        self.seen_system = ""
        self.seen_history: list = []

    def run_with_tools(self, system, history, user_text, tools, run_tool) -> str:
        self.seen_system, self.seen_history = system, history
        for name, arguments in self.calls:
            self.tool_results.append(run_tool(name, arguments))
        if self.fail:
            raise AiError("down")
        return self.answer

    def complete_json(self, system, user_text) -> dict:
        if self.fail:
            raise AiError("down")
        return self.draft


@pytest.fixture
def use_ai():
    def install(fake: FakeAi | None) -> FakeAi | None:
        app.dependency_overrides[get_ai] = lambda: fake
        return fake

    return install


def test_checkin_through_chat_uses_the_checkin_service(client, use_ai):
    client.post("/goals", json=GYM)
    fake = use_ai(FakeAi(calls=[("save_checkin", {"goal_id": "1", "done": True})], answer="[excited] Gata, bifat!"))

    reply = client.post("/chat", json={"text": "Am fost la sală"}).json()

    assert reply == {"reply": "Gata, bifat!", "mascot_state": "excited", "changed_goals": [], "checkin_created": True}
    assert fake.tool_results[0]["ok"] is True
    checkins = client.get("/checkin?goal_id=1").json()
    assert checkins[0]["done"] is True and checkins[0]["date"] == TODAY
    assert "id 1: „Sala”" in fake.seen_system  # the AI sees the goals with their ids


def test_chat_creates_and_edits_goals(client, use_ai):
    use_ai(FakeAi(calls=[
        ("create_goal", {"title": "Citit", "type": "activity", "minutes": 20, "target": 20, "unit": "zile"}),
        ("update_goal", {"goal_id": "1", "minutes": 30}),
    ]))
    reply = client.post("/chat", json={"text": "vreau să citesc 20 de zile"}).json()

    assert [(g["id"], g["minutes"], g["start_date"]) for g in reply["changed_goals"]] == [("1", 30, TODAY)]
    assert client.get("/goals").json()[0]["minutes"] == 30


def test_tool_errors_go_back_to_the_ai_not_to_the_user(client, use_ai):
    client.post("/goals", json={**GYM, "type": "screen_limit", "app": "com.instagram.android"})
    fake = use_ai(FakeAi(calls=[
        ("save_checkin", {"goal_id": "1", "done": True}),  # screen limits are never ticked
        ("save_checkin", {"goal_id": "99", "done": True}),
        ("delete_goal", {"goal_id": "1", "extra": 1}),
        ("drop_database", {}),
    ]))
    response = client.post("/chat", json={"text": "bifează tot"})

    assert response.status_code == 200
    assert fake.tool_results[0] == {"ok": False, "error": "Limitele de ecran se verifică automat, nu se bifează."}
    assert fake.tool_results[1] == {"ok": False, "error": "Golul nu există."}
    assert fake.tool_results[2] == {"ok": True}
    assert fake.tool_results[3]["ok"] is False
    assert response.json()["checkin_created"] is False


def test_no_checkin_in_the_future(client, use_ai):
    client.post("/goals", json=GYM)
    fake = use_ai(FakeAi(calls=[("save_checkin", {"goal_id": "1", "done": True, "date": "2999-01-01"})]))
    client.post("/chat", json={"text": "bifează mâine"})
    assert fake.tool_results[0]["ok"] is False


def test_history_is_saved_and_becomes_the_memory(client, use_ai):
    fake = use_ai(FakeAi(answer="[sad] Hmm."))
    client.post("/chat", json={"text": "salut"})
    client.post("/chat", json={"text": "mai ești?"})

    history = client.get("/chat").json()
    assert [(m["from_user"], m["text"]) for m in history] == [
        (True, "salut"), (False, "Hmm."), (True, "mai ești?"), (False, "Hmm.")
    ]
    assert "mascot_state" not in history[0] and history[1]["mascot_state"] == "sad"
    assert [(t.role, t.text) for t in fake.seen_history] == [("user", "salut"), ("assistant", "Hmm.")]


def test_without_ai_the_mascot_still_answers(client, use_ai):
    use_ai(None)
    reply = client.post("/chat", json={"text": "Check-in acum"}).json()
    assert reply["reply"] and reply["mascot_state"] == "neutral" and reply["checkin_created"] is False


def test_ai_failure_after_a_tool_call_does_not_hide_the_change(client, use_ai):
    client.post("/goals", json=GYM)
    use_ai(FakeAi(calls=[("save_checkin", {"goal_id": "1", "done": True})], fail=True))
    reply = client.post("/chat", json={"text": "am fost la sală"}).json()
    assert reply["checkin_created"] is True


def test_empty_message_is_rejected(client, use_ai):
    use_ai(FakeAi())
    assert client.post("/chat", json={"text": "   "}).status_code == 400


def test_goal_draft_is_not_saved(client, use_ai):
    use_ai(FakeAi(draft={"title": "Sală", "type": "activity", "minutes": 60, "app": "x", "target": 20,
                         "unit": "zile", "start_date": TODAY, "end_date": None}))
    draft = client.post("/chat/goal-draft", json={"text": "vreau la sală 20 de zile"}).json()

    assert draft["title"] == "Sală" and draft["target"] == 20 and draft["app"] is None and draft["id"] is None
    assert client.get("/goals").json() == []


def test_goal_draft_errors_are_readable(client, use_ai):
    use_ai(FakeAi(draft={"title": "Sală", "type": "zbor"}))
    assert client.post("/chat/goal-draft", json={"text": "ceva"}).json()["detail"].startswith("Nu am înțeles")
    use_ai(None)
    assert client.post("/chat/goal-draft", json={"text": "ceva"}).status_code == 400


def test_split_state():
    assert split_state("[Excited]  Super!", "neutral") == ("Super!", "excited")
    assert split_state("Fără stare", "sad") == ("Fără stare", "sad")


def test_the_ai_knows_hermi_by_the_same_name_as_the_app():
    assert f"Ești {MASCOT_NAME}" in chat_system_prompt("azi")
    config = Path(__file__).resolve().parents[2] / "app" / "lib" / "config.dart"
    if config.exists():  # the backend can be deployed without app/
        assert f"kMascotName = '{MASCOT_NAME}'" in config.read_text(encoding="utf-8")
