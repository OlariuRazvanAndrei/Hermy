"""/chat: the conversation with the mascot, and free text -> goal draft.

The AI never touches the database (AGENTS.md rule 2). Its tools below call the same service functions
as /goals and /checkin, so it can only do what the user can do by hand, with the same checks.
Without an AI (no key, network error, quota) the mascot still answers, with the /stats message.
"""

import logging
import re
from dataclasses import dataclass, field
from datetime import date
from typing import Any

from models import ChatMessage, ChatReply, Checkin, Goal, MascotState, ScreenTimeEntry, Stats
from services import checkins as checkin_service
from services import goals as goal_service
from services import mascot
from services import stats as stats_service
from services import weekly as weekly_service
from services.ai import AiClient, AiError, Tool, Turn
from services.dates import now_romania, today_romania
from services.db import Db
from services.errors import InvalidInputError, NotFoundError

log = logging.getLogger(__name__)

MEMORY_MESSAGES = 20  # how much of the past chat the AI sees: enough to remember yesterday's check-in
HISTORY_MESSAGES = 100  # how much GET /chat returns
TOP_APPS = 5
MAX_MESSAGE_LENGTH = 1000
STATE_TAG = re.compile(r"^\s*\[(happy|sad|neutral|excited|sleepy)\]\s*", re.IGNORECASE)
WEEKDAYS = ["luni", "marți", "miercuri", "joi", "vineri", "sâmbătă", "duminică"]
AI_DOWN_REPLY = "Am o mică pană de inspirație. Până îmi revin, bifează din Goluri și lasă telefonul jos!"

# --------------------------------------------------------------------- chat


def get_history(db: Db, user_id: str) -> list[ChatMessage]:
    return [ChatMessage(**row) for row in db.list_chat_messages(user_id, HISTORY_MESSAGES)]


def send_message(db: Db, ai: AiClient | None, user_id: str, text: str) -> ChatReply:
    """Runs one chat turn and saves both messages, so GET /chat shows them right after."""
    text = text.strip()
    if not text:
        raise InvalidInputError("Scrie-i ceva mascotei.")
    if len(text) > MAX_MESSAGE_LENGTH:
        raise InvalidInputError("Mesajul e prea lung. Spune-i mascotei pe scurt.")

    sent_at = now_romania()
    memory = _memory(db.list_chat_messages(user_id, MEMORY_MESSAGES))
    tools = _GoalTools(db, user_id)
    stats = stats_service.get_stats(db, user_id)

    reply, state = _ask_ai(db, ai, user_id, text, memory, tools, stats)
    db.insert_chat_messages([
        {"user_id": user_id, "from_user": True, "text": text, "mascot_state": None,
         "sent_at": sent_at.isoformat()},
        {"user_id": user_id, "from_user": False, "text": reply, "mascot_state": state,
         "sent_at": now_romania().isoformat()},
    ])
    return ChatReply(
        reply=reply,
        mascot_state=state,
        changed_goals=list(tools.changed_goals.values()),
        checkin_created=tools.checkin_created,
    )


def _ask_ai(
    db: Db, ai: AiClient | None, user_id: str, text: str, memory: list[Turn], tools: "_GoalTools", stats: Stats
) -> tuple[str, MascotState]:
    if ai is None:
        return _answer_without_ai(db, user_id, text, stats)
    system = mascot.chat_system_prompt(_situation(db, user_id, stats))
    try:
        answer = ai.run_with_tools(system, memory, text, TOOLS, tools.run)
    except AiError:
        log.exception("AI failed; answering without it")
        # The tools may have saved something before the failure: then the /stats message would be stale.
        if tools.changed_anything:
            return AI_DOWN_REPLY, "neutral"
        return _answer_without_ai(db, user_id, text, stats)
    return split_state(answer, fallback=stats.mascot_state)


def _answer_without_ai(db: Db, user_id: str, text: str, stats: Stats) -> tuple[str, MascotState]:
    """Fixed texts: the weekly summary if it was asked for, otherwise the /stats message."""
    if asks_for_weekly_summary(text):
        return weekly_service.weekly_message(weekly_service.get_weekly(db, user_id)), "happy"
    return stats.mascot_message, stats.mascot_state


def asks_for_weekly_summary(text: str) -> bool:
    """'Rezumat săptămânal', 'cum a fost săptămâna?'... Only for the no-AI path: the AI understands it by itself."""
    plain = text.lower().replace("ă", "a").replace("â", "a")
    return "rezumat" in plain or "cum a fost saptamana" in plain


def split_state(answer: str, fallback: MascotState) -> tuple[str, MascotState]:
    """'[happy] Bravo!' -> ('Bravo!', 'happy'). The AI picks its own state; without a tag we keep /stats'."""
    match = STATE_TAG.match(answer)
    if match is None:
        return answer.strip(), fallback
    return answer[match.end():].strip(), match.group(1).lower()


def _memory(rows: list[dict[str, Any]]) -> list[Turn]:
    """Past messages as alternating user/assistant turns, starting with the user (both APIs want that)."""
    turns: list[Turn] = []
    for row in rows:
        role = "user" if row["from_user"] else "assistant"
        if not turns and role == "assistant":
            continue
        if turns and turns[-1].role == role:
            turns[-1] = Turn(role, f"{turns[-1].text}\n{row['text']}")
        else:
            turns.append(Turn(role, row["text"]))
    # The new message is a user turn, so the memory must end with the mascot.
    if turns and turns[-1].role == "user":
        turns.pop()
    return turns


def _situation(db: Db, user_id: str, stats: Stats) -> str:
    """Today's data in plain text for the system prompt, so the AI never has to guess numbers or ids."""
    now = now_romania()
    today = now.date()
    goals = goal_service.list_goals(db, user_id)
    progress = {p.goal_id: p for p in stats.goals}
    lines = [
        f"Acum: {WEEKDAYS[today.weekday()]} {today.isoformat()}, ora {now:%H:%M} (România). "
        f"Ieri: {date.fromordinal(today.toordinal() - 1).isoformat()}.",
        f"Starea calculată de aplicație: {stats.mascot_state}. Serie generală: {stats.streak_days} zile.",
        f"Screen time azi: {_minutes(stats.screen_time_today_minutes)} "
        f"(media lui obișnuită: {_minutes(stats.baseline_minutes)}). "
        f"Timp recâștigat azi: {_minutes(stats.reclaimed_minutes)}. "
        f"Timp investit în tine azi: {_minutes(stats.invested_minutes)}.",
        "Goluri:" if goals else "Goluri: niciunul încă.",
    ]
    lines += [_goal_line(goal, progress.get(goal.id or "")) for goal in goals]
    lines.append(_top_apps_line(db, user_id, today))
    lines.append(weekly_service.describe(weekly_service.get_weekly(db, user_id)))
    return "\n".join(lines)


def _goal_line(goal: Goal, progress: Any) -> str:
    if goal.type == "screen_limit":
        line = f"- id {goal.id}: „{goal.title}” (screen_limit, max {goal.minutes} min/zi pe {goal.app})"
        if progress is not None:
            used = "fără date azi" if progress.today_minutes is None else f"{progress.today_minutes} min azi"
            line += f", {used}, serie {progress.streak_days} zile"
        return line
    line = f"- id {goal.id}: „{goal.title}” (activity, {goal.minutes} min, țintă {goal.target} {goal.unit})"
    if progress is not None:
        today_status = "BIFAT azi" if progress.done_today else "nebifat azi"
        line += f", {today_status}, progres {progress.percent}%, serie {progress.streak_days} zile"
    return line


def _top_apps_line(db: Db, user_id: str, today: date) -> str:
    entries = [ScreenTimeEntry(**row) for row in db.list_screen_time(user_id, today)]
    top = sorted(entries, key=lambda e: e.minutes, reverse=True)[:TOP_APPS]
    if not top:
        return "Top aplicații azi: fără date."
    apps = ", ".join(f"{e.app_label or e.app} ({e.app}) {_minutes(e.minutes)}" for e in top)
    return f"Top aplicații azi: {apps}."


def _minutes(minutes: int) -> str:
    return stats_service.pretty_minutes(minutes)


# -------------------------------------------------------------------- tools

_GOAL_FIELDS = {
    "title": {"type": "string", "description": "Titlu scurt în română, ex: „Sală”, „Max 1h pe Instagram”."},
    "type": {"type": "string", "enum": ["activity", "screen_limit"]},
    "minutes": {"type": "integer", "description": "Durata unei sesiuni (activity) sau limita pe zi (screen_limit)."},
    "app": {"type": "string", "description": "Doar la screen_limit: numele de pachet, ex: com.instagram.android."},
    "target": {"type": "integer", "description": "De câte ori în total, ex: 20."},
    "unit": {"type": "string", "enum": ["zile", "sesiuni"]},
    "end_date": {"type": "string", "description": "YYYY-MM-DD, doar dacă utilizatorul spune o dată de final."},
}

TOOLS = [
    Tool(
        name="create_goal",
        description="Creează un gol nou pentru utilizator. Începe azi.",
        parameters={"type": "object", "properties": _GOAL_FIELDS,
                    "required": ["title", "type", "minutes", "target", "unit"]},
    ),
    Tool(
        name="update_goal",
        description="Schimbă un gol existent. Trimite doar câmpurile care se schimbă.",
        parameters={"type": "object", "properties": {"goal_id": {"type": "string"}, **_GOAL_FIELDS},
                    "required": ["goal_id"]},
    ),
    Tool(
        name="delete_goal",
        description="Șterge un gol și check-in-urile lui. Doar după confirmarea clară a utilizatorului.",
        parameters={"type": "object", "properties": {"goal_id": {"type": "string"}}, "required": ["goal_id"]},
    ),
    Tool(
        name="save_checkin",
        description="Bifează (done true) sau marchează ca nefăcută (done false) o activitate. "
        "Doar goluri de tip activity.",
        parameters={
            "type": "object",
            "properties": {
                "goal_id": {"type": "string"},
                "done": {"type": "boolean"},
                "date": {"type": "string", "description": "YYYY-MM-DD; lipsește = azi."},
                "note": {"type": "string", "description": "Opțional, ce a zis utilizatorul, pe scurt."},
            },
            "required": ["goal_id", "done"],
        },
    ),
]


@dataclass
class _GoalTools:
    """Runs the AI's tool calls through the services and remembers what changed, for ChatReply."""

    db: Db
    user_id: str
    changed_goals: dict[str, Goal] = field(default_factory=dict)
    checkin_created: bool = False
    deleted_any: bool = False

    @property
    def changed_anything(self) -> bool:
        return bool(self.changed_goals) or self.checkin_created or self.deleted_any

    def run(self, name: str, arguments: dict[str, Any]) -> dict[str, Any]:
        """Never raises: errors go back to the AI as text, so it can tell the user what went wrong."""
        try:
            match name:
                case "create_goal":
                    return self._create_goal(arguments)
                case "update_goal":
                    return self._update_goal(arguments)
                case "delete_goal":
                    return self._delete_goal(arguments)
                case "save_checkin":
                    return self._save_checkin(arguments)
        except (InvalidInputError, NotFoundError) as error:
            return {"ok": False, "error": str(error)}
        except (ValueError, TypeError) as error:  # the AI sent a wrong type or a bad date
            return {"ok": False, "error": f"Argumente greșite: {error}"}
        return {"ok": False, "error": f"Unealta {name} nu există."}

    def _create_goal(self, arguments: dict[str, Any]) -> dict[str, Any]:
        goal = Goal(**_goal_fields(arguments), start_date=today_romania())
        saved = goal_service.create_goal(self.db, self.user_id, goal)
        self.changed_goals[saved.id or ""] = saved
        return {"ok": True, "goal": saved.model_dump(mode="json")}

    def _update_goal(self, arguments: dict[str, Any]) -> dict[str, Any]:
        goal_id = str(arguments["goal_id"])
        current = goal_service.get_goal(self.db, self.user_id, goal_id)
        # PUT replaces the whole goal, so start from the current one and change only what the AI sent.
        changed = current.model_copy(update=_goal_fields(arguments))
        saved = goal_service.update_goal(self.db, self.user_id, goal_id, Goal.model_validate(changed.model_dump()))
        self.changed_goals[goal_id] = saved
        return {"ok": True, "goal": saved.model_dump(mode="json")}

    def _delete_goal(self, arguments: dict[str, Any]) -> dict[str, Any]:
        goal_id = str(arguments["goal_id"])
        goal_service.delete_goal(self.db, self.user_id, goal_id)
        self.changed_goals.pop(goal_id, None)
        self.deleted_any = True
        return {"ok": True}

    def _save_checkin(self, arguments: dict[str, Any]) -> dict[str, Any]:
        day = date.fromisoformat(arguments["date"]) if arguments.get("date") else today_romania()
        if day > today_romania():
            raise InvalidInputError("Nu poți bifa o zi care n-a venit încă.")
        checkin = Checkin(
            goal_id=str(arguments["goal_id"]), date=day, done=bool(arguments["done"]), note=arguments.get("note")
        )
        saved = checkin_service.save_checkin(self.db, self.user_id, checkin)
        self.checkin_created = True
        return {"ok": True, "checkin": saved.model_dump(mode="json")}


def _goal_fields(arguments: dict[str, Any]) -> dict[str, Any]:
    """Only the goal fields the AI may set; never id, user_id or start_date."""
    fields = {key: arguments[key] for key in _GOAL_FIELDS if key in arguments}
    if "end_date" in fields and fields["end_date"]:
        fields["end_date"] = date.fromisoformat(fields["end_date"])
    return fields


# --------------------------------------------------------------- goal draft


def draft_goal(ai: AiClient | None, text: str) -> Goal:
    """Free text -> a goal the user checks in the form and then saves with POST /goals. Nothing is saved here."""
    text = text.strip()
    if not text:
        raise InvalidInputError("Scrie ce vrei să faci.")
    if ai is None:
        raise InvalidInputError("AI-ul nu e disponibil acum. Completează golul de mână.")
    try:
        raw = ai.complete_json(mascot.goal_draft_prompt(today_romania().isoformat()), text)
        draft = Goal.model_validate({**raw, "id": None, "user_id": None})
    except (AiError, ValueError) as error:  # pydantic's ValidationError is a ValueError
        log.warning("goal draft failed: %s", error)
        raise InvalidInputError("Nu am înțeles golul. Încearcă altfel sau completează-l de mână.") from error
    if draft.type == "activity":
        draft = draft.model_copy(update={"app": None})
    return draft
