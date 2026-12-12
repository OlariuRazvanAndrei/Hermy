"""The AI provider: Gemini or Claude, picked from .env (AI_PROVIDER, AI_API_KEY, AI_MODEL).

Both clients do the same two things:
- run_with_tools(): a conversation where the model may call our tools (create a goal, save a check-in...)
  several times before it gives its final text. The tools themselves run in services/chat.py,
  through the same functions as /goals and /checkin (AGENTS.md rule 2).
- complete_json(): one question, one JSON object back (free text -> goal draft).

Plain HTTP with httpx, no provider SDKs: one dependency, and both APIs are visible in one file.
Any failure (no network, bad key, quota, odd response) is raised as AiError; the caller falls back.
"""

import json
import logging
import os
from collections.abc import Callable
from dataclasses import dataclass
from functools import lru_cache
from typing import Any, Literal, Protocol

import httpx

log = logging.getLogger(__name__)

DEFAULT_MODELS = {"gemini": "gemini-3.5-flash", "claude": "claude-haiku-5-5"}
REQUEST_TIMEOUT_SECONDS = 25  # the app waits 60 s for POST /chat, and the model may need 2-3 calls
MAX_TOOL_ROUNDS = 5  # stops a model that keeps calling tools forever
MAX_OUTPUT_TOKENS = 1024

Role = Literal["user", "assistant"]
ToolRunner = Callable[[str, dict[str, Any]], dict[str, Any]]


class AiError(Exception):
    """The AI could not answer. Never shown to the user as is."""


@dataclass(frozen=True)
class Turn:
    """One message of the past conversation, as plain text."""

    role: Role
    text: str


@dataclass(frozen=True)
class Tool:
    """A function the model may call. `parameters` is a JSON Schema object."""

    name: str
    description: str
    parameters: dict[str, Any]


class AiClient(Protocol):
    def run_with_tools(
        self, system: str, history: list[Turn], user_text: str, tools: list[Tool], run_tool: ToolRunner
    ) -> str: ...

    def complete_json(self, system: str, user_text: str) -> dict[str, Any]: ...


class GeminiClient:
    """Google Gemini, generateContent REST API."""

    URL = "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"

    def __init__(self, api_key: str, model: str) -> None:
        self.api_key = api_key
        self.model = model

    def run_with_tools(
        self, system: str, history: list[Turn], user_text: str, tools: list[Tool], run_tool: ToolRunner
    ) -> str:
        contents = [_gemini_text(turn.role, turn.text) for turn in history]
        contents.append(_gemini_text("user", user_text))
        declarations = [{"name": t.name, "description": t.description, "parameters": t.parameters} for t in tools]

        for _ in range(MAX_TOOL_ROUNDS):
            content = self._generate(
                {"system_instruction": {"parts": [{"text": system}]}, "contents": contents,
                 "tools": [{"functionDeclarations": declarations}]}
            )
            calls = [part["functionCall"] for part in content.get("parts", []) if "functionCall" in part]
            if not calls:
                return _gemini_answer(content)
            # Sent back unchanged: newer Gemini models attach a signature to their tool calls and check it.
            contents.append(content)
            contents.append({"role": "user", "parts": [_gemini_tool_result(call, run_tool) for call in calls]})
        raise AiError("too many tool rounds")

    def complete_json(self, system: str, user_text: str) -> dict[str, Any]:
        content = self._generate(
            {"system_instruction": {"parts": [{"text": system}]}, "contents": [_gemini_text("user", user_text)],
             "generationConfig": {"responseMimeType": "application/json"}}
        )
        return _parse_json(_gemini_answer(content))

    def _generate(self, body: dict[str, Any]) -> dict[str, Any]:
        body.setdefault("generationConfig", {})["maxOutputTokens"] = MAX_OUTPUT_TOKENS
        data = _post(self.URL.format(model=self.model), {"x-goog-api-key": self.api_key}, body)
        try:
            return data["candidates"][0]["content"]
        except (KeyError, IndexError, TypeError) as error:  # e.g. blocked by the safety filter
            raise AiError(f"unexpected Gemini response: {data}") from error


def _gemini_text(role: Role, text: str) -> dict[str, Any]:
    return {"role": "model" if role == "assistant" else "user", "parts": [{"text": text}]}


def _gemini_tool_result(call: dict[str, Any], run_tool: ToolRunner) -> dict[str, Any]:
    response: dict[str, Any] = {"name": call["name"], "response": run_tool(call["name"], call.get("args") or {})}
    if "id" in call:
        response["id"] = call["id"]
    return {"functionResponse": response}


def _gemini_answer(content: dict[str, Any]) -> str:
    # Parts marked "thought" are the model's private reasoning, not the answer.
    text = "".join(p.get("text", "") for p in content.get("parts", []) if not p.get("thought"))
    if not text.strip():
        raise AiError("empty Gemini answer")
    return text.strip()


class ClaudeClient:
    """Anthropic Claude, Messages REST API."""

    URL = "https://api.anthropic.com/v1/messages"

    def __init__(self, api_key: str, model: str) -> None:
        self.api_key = api_key
        self.model = model

    def run_with_tools(
        self, system: str, history: list[Turn], user_text: str, tools: list[Tool], run_tool: ToolRunner
    ) -> str:
        messages: list[dict[str, Any]] = [{"role": turn.role, "content": turn.text} for turn in history]
        messages.append({"role": "user", "content": user_text})
        tool_specs = [{"name": t.name, "description": t.description, "input_schema": t.parameters} for t in tools]

        for _ in range(MAX_TOOL_ROUNDS):
            data = self._create({"system": system, "messages": messages, "tools": tool_specs})
            blocks = data.get("content", [])
            calls = [block for block in blocks if block.get("type") == "tool_use"]
            if data.get("stop_reason") != "tool_use" or not calls:
                return _claude_answer(blocks)
            messages.append({"role": "assistant", "content": blocks})
            results = [
                {"type": "tool_result", "tool_use_id": call["id"],
                 "content": json.dumps(run_tool(call["name"], call.get("input") or {}), ensure_ascii=False)}
                for call in calls
            ]
            messages.append({"role": "user", "content": results})
        raise AiError("too many tool rounds")

    def complete_json(self, system: str, user_text: str) -> dict[str, Any]:
        data = self._create({"system": system, "messages": [{"role": "user", "content": user_text}]})
        return _parse_json(_claude_answer(data.get("content", [])))

    def _create(self, body: dict[str, Any]) -> dict[str, Any]:
        headers = {"x-api-key": self.api_key, "anthropic-version": "2023-06-01"}
        return _post(self.URL, headers, {"model": self.model, "max_tokens": MAX_OUTPUT_TOKENS, **body})


def _claude_answer(blocks: list[dict[str, Any]]) -> str:
    text = "".join(block.get("text", "") for block in blocks if block.get("type") == "text")
    if not text.strip():
        raise AiError("empty Claude answer")
    return text.strip()


def _post(url: str, headers: dict[str, str], body: dict[str, Any]) -> dict[str, Any]:
    try:
        response = httpx.post(url, headers=headers, json=body, timeout=REQUEST_TIMEOUT_SECONDS)
    except httpx.HTTPError as error:
        raise AiError(f"network error: {error}") from error
    if response.status_code >= 400:
        # The body says why (bad key, quota, unknown model); it goes to the server log only.
        raise AiError(f"HTTP {response.status_code}: {response.text[:500]}")
    return response.json()


def _parse_json(text: str) -> dict[str, Any]:
    """Models sometimes wrap JSON in ```json fences even when told not to."""
    cleaned = text.strip().removeprefix("```json").removeprefix("```").removesuffix("```").strip()
    try:
        value = json.loads(cleaned)
    except json.JSONDecodeError as error:
        raise AiError(f"not JSON: {text[:200]}") from error
    if not isinstance(value, dict):
        raise AiError(f"expected a JSON object: {text[:200]}")
    return value


@lru_cache
def get_ai() -> AiClient | None:
    """The configured AI, or None without AI_API_KEY (the chat then answers without AI).

    FastAPI injects it with Depends(get_ai); tests replace it with a fake.
    """
    api_key = os.getenv("AI_API_KEY")
    if not api_key:
        log.warning("AI_API_KEY missing: the mascot answers with fixed texts.")
        return None
    provider = os.getenv("AI_PROVIDER", "gemini").strip().lower()
    if provider not in DEFAULT_MODELS:
        log.error("AI_PROVIDER must be 'gemini' or 'claude', not %r: the mascot answers with fixed texts.", provider)
        return None
    model = os.getenv("AI_MODEL") or DEFAULT_MODELS[provider]
    return GeminiClient(api_key, model) if provider == "gemini" else ClaudeClient(api_key, model)
