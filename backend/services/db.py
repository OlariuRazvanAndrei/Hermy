"""Storage layer: the only file that talks to the database.

Two implementations with the same methods:
- SupabaseDb: the real one, used when SUPABASE_URL and SUPABASE_KEY are set.
- MemoryDb: a Python dict, used when they are not (local runs without keys, tests).
  Data is lost on restart.

Rows are plain dicts with the column names from supabase/schema.sql.
The service layer (services/goals.py etc.) decides what is allowed; this file only reads and writes.
"""

import logging
import os
from datetime import date
from functools import lru_cache
from typing import Any, Protocol

Row = dict[str, Any]
log = logging.getLogger(__name__)


class Db(Protocol):
    def list_goals(self, user_id: str) -> list[Row]: ...
    def get_goal(self, user_id: str, goal_id: str) -> Row | None: ...
    def insert_goal(self, row: Row) -> Row: ...
    def update_goal(self, user_id: str, goal_id: str, row: Row) -> Row | None: ...
    def delete_goal(self, user_id: str, goal_id: str) -> bool: ...
    def list_checkins(self, goal_ids: list[str]) -> list[Row]: ...
    def upsert_checkin(self, row: Row) -> Row: ...
    def upsert_screen_time(self, rows: list[Row]) -> None: ...
    def list_screen_time(self, user_id: str, since: date | None = None) -> list[Row]: ...
    def list_chat_messages(self, user_id: str, limit: int) -> list[Row]: ...
    def insert_chat_messages(self, rows: list[Row]) -> None: ...


class SupabaseDb:
    def __init__(self, url: str, key: str) -> None:
        from supabase import create_client  # imported here so tests don't need the network

        self.client = create_client(url, key)

    def list_goals(self, user_id: str) -> list[Row]:
        return self.client.table("goals").select("*").eq("user_id", user_id).order("id").execute().data

    def get_goal(self, user_id: str, goal_id: str) -> Row | None:
        if not goal_id.isdigit():
            return None
        rows = self.client.table("goals").select("*").eq("user_id", user_id).eq("id", goal_id).execute().data
        return rows[0] if rows else None

    def insert_goal(self, row: Row) -> Row:
        return self.client.table("goals").insert(row).execute().data[0]

    def update_goal(self, user_id: str, goal_id: str, row: Row) -> Row | None:
        if not goal_id.isdigit():
            return None
        rows = self.client.table("goals").update(row).eq("user_id", user_id).eq("id", goal_id).execute().data
        return rows[0] if rows else None

    def delete_goal(self, user_id: str, goal_id: str) -> bool:
        if not goal_id.isdigit():
            return False
        # The check-ins go too: "on delete cascade" in schema.sql.
        rows = self.client.table("goals").delete().eq("user_id", user_id).eq("id", goal_id).execute().data
        return bool(rows)

    def list_checkins(self, goal_ids: list[str]) -> list[Row]:
        if not goal_ids:
            return []
        return self.client.table("checkins").select("*").in_("goal_id", goal_ids).execute().data

    def upsert_checkin(self, row: Row) -> Row:
        # on_conflict: same goal + same day updates the existing row and keeps its id.
        return self.client.table("checkins").upsert(row, on_conflict="goal_id,date").execute().data[0]

    def upsert_screen_time(self, rows: list[Row]) -> None:
        if rows:
            self.client.table("screen_time").upsert(rows, on_conflict="user_id,date,app").execute()

    def list_screen_time(self, user_id: str, since: date | None = None) -> list[Row]:
        query = self.client.table("screen_time").select("*").eq("user_id", user_id)
        if since is not None:
            query = query.gte("date", since.isoformat())
        return query.execute().data

    def list_chat_messages(self, user_id: str, limit: int) -> list[Row]:
        """The last `limit` messages, oldest first."""
        rows = (
            self.client.table("chat_messages").select("*").eq("user_id", user_id)
            .order("id", desc=True).limit(limit).execute().data
        )
        return list(reversed(rows))

    def insert_chat_messages(self, rows: list[Row]) -> None:
        if rows:
            self.client.table("chat_messages").insert(rows).execute()

    def user_id_from_token(self, token: str) -> str | None:
        """Asks Supabase Auth who owns this login token. None if it is invalid."""
        try:
            response = self.client.auth.get_user(token)
        except Exception:  # expired, malformed, or signed by another project
            return None
        return response.user.id if response and response.user else None


class MemoryDb:
    """Same behavior as SupabaseDb, kept in memory. Dates are stored as ISO strings, like Supabase returns them."""

    def __init__(self) -> None:
        self.goals: dict[str, Row] = {}
        self.checkins: dict[tuple[str, str], Row] = {}  # (goal_id, date) -> row
        self.screen_time: dict[tuple[str, str, str], Row] = {}  # (user_id, date, app) -> row
        self.chat_messages: list[Row] = []  # in insert order = oldest first
        self.next_id = 1

    def _new_id(self) -> str:
        self.next_id += 1
        return str(self.next_id - 1)

    def list_goals(self, user_id: str) -> list[Row]:
        return [dict(g) for g in self.goals.values() if g["user_id"] == user_id]

    def get_goal(self, user_id: str, goal_id: str) -> Row | None:
        goal = self.goals.get(goal_id)
        return dict(goal) if goal and goal["user_id"] == user_id else None

    def insert_goal(self, row: Row) -> Row:
        saved = {**row, "id": self._new_id()}
        self.goals[saved["id"]] = saved
        return dict(saved)

    def update_goal(self, user_id: str, goal_id: str, row: Row) -> Row | None:
        if self.get_goal(user_id, goal_id) is None:
            return None
        self.goals[goal_id] = {**self.goals[goal_id], **row}
        return dict(self.goals[goal_id])

    def delete_goal(self, user_id: str, goal_id: str) -> bool:
        if self.get_goal(user_id, goal_id) is None:
            return False
        del self.goals[goal_id]
        self.checkins = {k: v for k, v in self.checkins.items() if k[0] != goal_id}
        return True

    def list_checkins(self, goal_ids: list[str]) -> list[Row]:
        return [dict(c) for c in self.checkins.values() if c["goal_id"] in goal_ids]

    def upsert_checkin(self, row: Row) -> Row:
        key = (row["goal_id"], row["date"])
        old = self.checkins.get(key)
        saved = {**row, "id": old["id"] if old else self._new_id()}
        self.checkins[key] = saved
        return dict(saved)

    def upsert_screen_time(self, rows: list[Row]) -> None:
        for row in rows:
            self.screen_time[(row["user_id"], row["date"], row["app"])] = dict(row)

    def list_screen_time(self, user_id: str, since: date | None = None) -> list[Row]:
        return [
            dict(r)
            for r in self.screen_time.values()
            if r["user_id"] == user_id and (since is None or r["date"] >= since.isoformat())
        ]

    def list_chat_messages(self, user_id: str, limit: int) -> list[Row]:
        return [dict(m) for m in self.chat_messages if m["user_id"] == user_id][-limit:]

    def insert_chat_messages(self, rows: list[Row]) -> None:
        self.chat_messages.extend(dict(row) for row in rows)


@lru_cache
def get_db() -> Db:
    """The database for the whole app, created on the first request. FastAPI injects it with Depends(get_db)."""
    url, key = os.getenv("SUPABASE_URL"), os.getenv("SUPABASE_KEY")
    if url and key:
        return SupabaseDb(url, key)
    log.warning("SUPABASE_URL/SUPABASE_KEY missing: using the in-memory database (data is lost on restart).")
    return MemoryDb()
