"""Goal logic. Used by routers/goals.py and, later, by the AI's tool calling (same functions, one path)."""

from models import Goal
from services.db import Db
from services.errors import InvalidInputError, NotFoundError

NOT_FOUND = "Golul nu există."


def _to_row(goal: Goal, user_id: str) -> dict:
    """The columns we write. id is left out: the database creates it and it never changes."""
    _validate(goal)
    row = goal.model_dump(mode="json", exclude={"id"})
    row["user_id"] = user_id  # never trust user_id from the request body
    if goal.type == "activity":
        row["app"] = None
    return row


def _validate(goal: Goal) -> None:
    if not goal.title.strip():
        raise InvalidInputError("Golul are nevoie de un titlu.")
    if goal.minutes < 0 or goal.target < 0:
        raise InvalidInputError("Minutele și ținta nu pot fi negative.")
    if goal.type == "screen_limit" and not goal.app:
        raise InvalidInputError("Alege aplicația pe care vrei s-o limitezi.")
    if goal.end_date is not None and goal.end_date < goal.start_date:
        raise InvalidInputError("Data de final e înaintea datei de start.")


def list_goals(db: Db, user_id: str) -> list[Goal]:
    return [Goal(**row) for row in db.list_goals(user_id)]


def get_goal(db: Db, user_id: str, goal_id: str) -> Goal:
    row = db.get_goal(user_id, goal_id)
    if row is None:
        raise NotFoundError(NOT_FOUND)
    return Goal(**row)


def create_goal(db: Db, user_id: str, goal: Goal) -> Goal:
    return Goal(**db.insert_goal(_to_row(goal, user_id)))


def update_goal(db: Db, user_id: str, goal_id: str, goal: Goal) -> Goal:
    """Replaces the whole goal (PUT). The id comes from the URL, not from the body."""
    row = db.update_goal(user_id, goal_id, _to_row(goal, user_id))
    if row is None:
        raise NotFoundError(NOT_FOUND)
    return Goal(**row)


def delete_goal(db: Db, user_id: str, goal_id: str) -> None:
    """Deletes the goal and its check-ins."""
    if not db.delete_goal(user_id, goal_id):
        raise NotFoundError(NOT_FOUND)
