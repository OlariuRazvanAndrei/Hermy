"""Pydantic models: the JSON shapes from docs/api-contract.md.

FastAPI uses them to validate requests (wrong type -> 422) and to serialize responses.
"""

from datetime import date, datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict

GoalType = Literal["activity", "screen_limit"]
MascotState = Literal["happy", "sad", "neutral", "excited", "sleepy"]


class ApiModel(BaseModel):
    # Supabase returns numeric ids; the app expects strings ("1", not 1).
    model_config = ConfigDict(coerce_numbers_to_str=True)


class Goal(ApiModel):
    id: str | None = None  # set by the backend on create
    user_id: str | None = None  # always taken from the request's user, never from the body
    title: str
    type: GoalType = "activity"
    minutes: int = 0  # activity duration, or the daily limit for screen_limit
    app: str | None = None  # package name, only for screen_limit
    target: int = 1
    unit: str = "zile"
    start_date: date
    end_date: date | None = None


class Checkin(ApiModel):
    id: str | None = None
    goal_id: str
    date: date
    done: bool
    note: str | None = None
    ai_reply: str | None = None  # filled in by the backend


class ScreenTimeEntry(ApiModel):
    user_id: str | None = None
    date: date
    app: str
    minutes: int
    app_label: str | None = None


class GoalProgress(ApiModel):
    goal_id: str
    title: str
    type: GoalType
    percent: int
    streak_days: int
    done_today: bool
    today_minutes: int | None = None  # screen_limit only
    limit_minutes: int | None = None  # screen_limit only


class Stats(ApiModel):
    mascot_state: MascotState
    mascot_message: str
    streak_days: int
    screen_time_today_minutes: int
    baseline_minutes: int
    reclaimed_minutes: int  # measured by the phone
    invested_minutes: int  # declared via check-ins; never added to reclaimed_minutes
    goals: list[GoalProgress]


class ChatRequest(ApiModel):
    text: str


class ChatReply(ApiModel):
    reply: str
    mascot_state: MascotState
    changed_goals: list[Goal]  # created or edited by the mascot in this message
    checkin_created: bool


class ChatMessage(ApiModel):
    from_user: bool
    text: str
    sent_at: datetime
    mascot_state: MascotState | None = None  # only on the mascot's messages


class GoalDraftRequest(ApiModel):
    text: str
