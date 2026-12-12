"""Screen time sent by the phone (Android usage access)."""

from datetime import timedelta

from models import ScreenTimeEntry
from services.dates import today_romania
from services.db import Db
from services.errors import InvalidInputError


def save_screen_time(db: Db, user_id: str, entries: list[ScreenTimeEntry]) -> None:
    """Upsert: the phone re-sends the last 7 days, so a new value replaces the old one (no adding up)."""
    if any(e.minutes < 0 for e in entries):
        raise InvalidInputError("Minutele nu pot fi negative.")
    rows = [{**e.model_dump(mode="json"), "user_id": user_id} for e in entries]
    db.upsert_screen_time(rows)


def list_screen_time(db: Db, user_id: str, days: int = 7) -> list[ScreenTimeEntry]:
    """The last `days` days, today included, most minutes first."""
    since = today_romania() - timedelta(days=days - 1)
    entries = [ScreenTimeEntry(**row) for row in db.list_screen_time(user_id, since)]
    return sorted(entries, key=lambda e: e.minutes, reverse=True)
