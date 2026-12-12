"""Check-in logic. Only `activity` goals get check-ins; `screen_limit` goals are judged from screen time."""

from models import Checkin, Goal
from services import goals as goal_service
from services.db import Db
from services.errors import InvalidInputError


def list_checkins(db: Db, user_id: str, goal_id: str | None = None) -> list[Checkin]:
    """The user's check-ins, newest first. With goal_id, only that goal's."""
    if goal_id is not None:
        goal_ids = [goal_service.get_goal(db, user_id, goal_id).id]
    else:
        goal_ids = [g.id for g in goal_service.list_goals(db, user_id)]
    checkins = [Checkin(**row) for row in db.list_checkins(goal_ids)]
    return sorted(checkins, key=lambda c: c.date, reverse=True)


def save_checkin(db: Db, user_id: str, checkin: Checkin) -> Checkin:
    """One check-in per goal per day: a second one replaces the first and keeps its id."""
    goal = goal_service.get_goal(db, user_id, checkin.goal_id)  # 404 if it isn't this user's goal
    if goal.type != "activity":
        raise InvalidInputError("Limitele de ecran se verifică automat, nu se bifează.")
    row = checkin.model_dump(mode="json", exclude={"id"})
    row["ai_reply"] = checkin_reply(goal, checkin.done)
    return Checkin(**db.upsert_checkin(row))


def checkin_reply(goal: Goal, done: bool) -> str | None:
    """The mascot's short reaction to a check-in.

    TODO(R4): replace with a call to services/ai.py. If the AI fails, return None:
    the check-in is still saved and the app shows "Bifat.".
    """
    if done:
        return f"Bravo! {goal.minutes} de minute pentru tine azi. Ține-o tot așa!"
    return "E ok, mâine o luăm de la capăt."
