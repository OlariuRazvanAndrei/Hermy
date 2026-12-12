#!/usr/bin/env python3
"""Seed a Hermes backend with the 14-day demo dataset from app/lib/services/demo_data.dart.

Uses only the public HTTP API from docs/api-contract.md (no direct Supabase access).
Zero third-party dependencies: runs with any Python 3.10+ interpreter.
"""

from __future__ import annotations

import argparse
import json
import sys
import urllib.error
import urllib.request
from datetime import date, datetime, timedelta, timezone
from typing import Any
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

DEFAULT_BASE_URL = "https://hermes-api-ijen.onrender.com"
WAKE_TIMEOUT_SECONDS = 60
REQUEST_TIMEOUT_SECONDS = 20

INSTAGRAM = "com.instagram.android"
TIKTOK = "com.zhiliaoapp.musically"
YOUTUBE = "com.google.android.youtube"
WHATSAPP = "com.whatsapp"
CHROME = "com.android.chrome"

APP_LABELS: dict[str, str] = {
    INSTAGRAM: "Instagram",
    TIKTOK: "TikTok",
    YOUTUBE: "YouTube",
    WHATSAPP: "WhatsApp",
    CHROME: "Chrome",
}

# Total screen time per day, oldest first (index 0 = 13 days ago, last = today).
# First 6 days form the 300 min (5h) baseline; drops step by step to 180 min (3h) today.
DAILY_TOTALS: tuple[int, ...] = (
    310, 295, 305, 290, 300, 300,
    285, 270, 255, 235, 220, 205, 190, 180,
)

# Instagram minutes per day, same order (under the 60 min limit for the last 4 days).
INSTAGRAM_MINUTES: tuple[int, ...] = (
    95, 90, 100, 85, 92, 88,
    80, 75, 70, 66, 58, 52, 48, 42,
)

# Check-ins keyed by "days ago": (done, note). Exact mirror of _gym and _reading in demo_data.dart.
GYM_CHECKINS: dict[int, tuple[bool, str | None]] = {
    13: (True, "Prima sesiune, piept și triceps"),
    12: (True, None),
    11: (False, "Am avut ore până seara"),
    10: (True, "Picioare, greu dar bine"),
    9: (True, None),
    8: (False, "Obosit după examen"),
    7: (True, "Spate + biceps"),
    6: (False, "A plouat și am rămas acasă"),
    5: (True, None),
    4: (True, "Cardio 30 min și stretching"),
    3: (False, "Am uitat sacul acasă"),
    2: (True, "Am mers cu Andrei"),
    1: (True, None),
    0: (True, "Dimineață, înainte de curs"),
}

# Today (day 0) is intentionally omitted so the live demo has an open check-in.
READING_CHECKINS: dict[int, tuple[bool, str | None]] = {
    13: (False, "Am ieșit cu prietenii"),
    12: (True, None),
    11: (True, "Încă 20 de pagini"),
    10: (False, "Am adormit devreme"),
    9: (True, None),
    8: (True, "Capitolul despre obiceiuri"),
    7: (True, None),
    6: (False, "Nu mi-a ieșit timpul"),
    5: (True, "Am terminat un capitol"),
    4: (True, None),
    3: (True, "30 de minute, nu mi-a venit să mă opresc"),
    2: (True, None),
    1: (True, "Citit în pat, fără telefon"),
}


def _romania_utc_offset(utc_now: datetime) -> timedelta:
    """EU DST rule fallback when Windows lacks the optional tzdata package."""
    def last_sunday_utc(month: int) -> datetime:
        last_day = datetime(utc_now.year, month, 31, 1, tzinfo=timezone.utc)
        days_since_sunday = (last_day.weekday() + 1) % 7
        return last_day - timedelta(days=days_since_sunday)

    is_summer = last_sunday_utc(3) <= utc_now < last_sunday_utc(10)
    return timedelta(hours=3 if is_summer else 2)


def today_romania() -> date:
    """Current calendar day in Romania (Europe/Bucharest), independent of local timezone."""
    try:
        return datetime.now(ZoneInfo("Europe/Bucharest")).date()
    except ZoneInfoNotFoundError:
        utc_now = datetime.now(timezone.utc)
        return (utc_now + _romania_utc_offset(utc_now)).date()


def _round_half_up_percent(value: int, percent: int) -> int:
    """Match Dart's (value * percent / 100).round() instead of Python's banker's rounding."""
    return (value * percent + 50) // 100


def build_goals(start_date: date) -> list[dict[str, Any]]:
    start = start_date.isoformat()
    return [
        {
            "title": "Sală",
            "type": "activity",
            "minutes": 60,
            "app": None,
            "target": 16,
            "unit": "sesiuni",
            "start_date": start,
            "end_date": None,
        },
        {
            "title": "Citit",
            "type": "activity",
            "minutes": 20,
            "app": None,
            "target": 25,
            "unit": "zile",
            "start_date": start,
            "end_date": None,
        },
        {
            "title": "Max 60 min Instagram",
            "type": "screen_limit",
            "minutes": 60,
            "app": INSTAGRAM,
            "target": 7,
            "unit": "zile",
            "start_date": start,
            "end_date": None,
        },
    ]


def build_screen_time(today: date) -> list[dict[str, Any]]:
    """Build 14 days x 5 apps screen-time entries matching demo_data.dart minute for minute."""
    entries: list[dict[str, Any]] = []
    total_days = len(DAILY_TOTALS)
    for index, total in enumerate(DAILY_TOTALS):
        day = (today - timedelta(days=total_days - 1 - index)).isoformat()
        instagram = INSTAGRAM_MINUTES[index]
        rest = total - instagram
        tiktok = _round_half_up_percent(rest, 30)
        youtube = _round_half_up_percent(rest, 30)
        whatsapp = _round_half_up_percent(rest, 20)
        chrome = rest - tiktok - youtube - whatsapp
        per_app = {
            INSTAGRAM: instagram,
            TIKTOK: tiktok,
            YOUTUBE: youtube,
            WHATSAPP: whatsapp,
            CHROME: chrome,
        }
        for app, minutes in per_app.items():
            entries.append(
                {
                    "date": day,
                    "app": app,
                    "minutes": minutes,
                    "app_label": APP_LABELS[app],
                }
            )
    return entries


def build_checkins(goal_id: str, today: date, schedule: dict[int, tuple[bool, str | None]]) -> list[dict[str, Any]]:
    """Build check-in payloads oldest first."""
    payloads: list[dict[str, Any]] = []
    for days_ago in sorted(schedule.keys(), reverse=True):
        done, note = schedule[days_ago]
        payloads.append(
            {
                "goal_id": goal_id,
                "date": (today - timedelta(days=days_ago)).isoformat(),
                "done": done,
                "note": note,
                "ai_reply": None,
            }
        )
    return payloads


class ApiClient:
    """Minimal JSON HTTP client over urllib using only the Python standard library."""

    def __init__(self, base_url: str) -> None:
        self.base_url = base_url.rstrip("/")

    def request(
        self,
        method: str,
        path: str,
        body: Any = None,
        timeout: int = REQUEST_TIMEOUT_SECONDS,
    ) -> Any:
        url = f"{self.base_url}{path}"
        data = None if body is None else json.dumps(body, ensure_ascii=False).encode("utf-8")
        headers = {"Accept": "application/json"}
        if data is not None:
            headers["Content-Type"] = "application/json; charset=utf-8"

        req = urllib.request.Request(url, data=data, headers=headers, method=method)
        try:
            with urllib.request.urlopen(req, timeout=timeout) as response:
                raw = response.read()
                if not raw:
                    return None
                return json.loads(raw.decode("utf-8"))
        except urllib.error.HTTPError as error:
            detail = _extract_error_detail(error)
            raise RuntimeError(f"{method} {path} a eșuat ({error.code}): {detail}") from error
        except (urllib.error.URLError, TimeoutError) as error:
            raise RuntimeError(f"Nu s-a putut contacta {url}: {error}") from error


def _extract_error_detail(error: urllib.error.HTTPError) -> str:
    try:
        payload = json.loads(error.read().decode("utf-8"))
        if isinstance(payload, dict) and "detail" in payload:
            return str(payload["detail"])
        return str(payload)
    except Exception:
        return error.reason or "eroare necunoscută"


def pretty_minutes(minutes: int) -> str:
    hours, mins = divmod(minutes, 60)
    if hours == 0:
        return f"{mins} min"
    if mins == 0:
        return f"{hours}h"
    return f"{hours}h {mins}m"


def reset_goals(client: ApiClient) -> int:
    """Delete all existing goals (which also deletes their check-ins per contract)."""
    existing: list[dict[str, Any]] = client.request("GET", "/goals")
    for goal in existing:
        client.request("DELETE", f"/goals/{goal['id']}")
    return len(existing)


def seed(client: ApiClient, reset: bool) -> dict[str, Any]:
    """Wake the server, optionally reset goals, upload demo data, and return GET /stats."""
    print("Se trezește serverul…", flush=True)
    client.request("GET", "/health", timeout=WAKE_TIMEOUT_SECONDS)

    if reset:
        deleted = reset_goals(client)
        print(f"Reset: {deleted} goluri existente șterse.", flush=True)

    today = today_romania()
    start_date = today - timedelta(days=len(DAILY_TOTALS) - 1)

    created_goals: dict[str, str] = {}
    for goal_payload in build_goals(start_date):
        saved = client.request("POST", "/goals", body=goal_payload)
        created_goals[saved["title"]] = str(saved["id"])
    print(f"Goluri create: {len(created_goals)}", flush=True)

    checkin_count = 0
    for title, schedule in (("Sală", GYM_CHECKINS), ("Citit", READING_CHECKINS)):
        for payload in build_checkins(created_goals[title], today, schedule):
            client.request("POST", "/checkin", body=payload)
            checkin_count += 1
    print(f"Check-in-uri trimise: {checkin_count}", flush=True)

    screen_entries = build_screen_time(today)
    client.request("POST", "/screen-time", body=screen_entries)
    print(f"Intrări screen time trimise: {len(screen_entries)} ({len(DAILY_TOTALS)} zile)", flush=True)

    return client.request("GET", "/stats")


def print_stats(stats: dict[str, Any]) -> None:
    print("\n--- Rezultat GET /stats ---")
    print(f"Mascotă: {stats['mascot_state']} – {stats['mascot_message']}")
    print(
        f"Timp recâștigat: {pretty_minutes(stats['reclaimed_minutes'])} "
        f"({stats['reclaimed_minutes']} min; baseline {pretty_minutes(stats['baseline_minutes'])}, "
        f"azi {pretty_minutes(stats['screen_time_today_minutes'])})"
    )
    print(
        f"Timp investit azi: {pretty_minutes(stats['invested_minutes'])} | "
        f"Serie generală: {stats['streak_days']} zile"
    )
    print("Goluri:")
    for goal in stats["goals"]:
        status = "bifat azi" if goal["done_today"] else "nebifat azi"
        extra = ""
        if goal["type"] == "screen_limit":
            status = "respectat azi" if goal["done_today"] else "depășit azi"
            extra = f", {goal['today_minutes']}/{goal['limit_minutes']} min"
        print(
            f"  - {goal['title']}: {goal['percent']}% "
            f"(serie {goal['streak_days']} zile, {status}{extra})"
        )


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Încarcă datele demo pe 14 zile într-un backend Hermes prin API."
    )
    parser.add_argument(
        "--base-url",
        default=DEFAULT_BASE_URL,
        help=f"URL-ul backend-ului (implicit: {DEFAULT_BASE_URL})",
    )
    parser.add_argument(
        "--reset",
        action="store_true",
        help="Șterge golurile existente (DELETE /goals/{id}) înainte de încărcare.",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if hasattr(sys.stderr, "reconfigure"):
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")

    args = parse_args(argv)
    client = ApiClient(args.base_url)
    try:
        stats = seed(client, reset=args.reset)
    except RuntimeError as error:
        print(f"Eroare: {error}", file=sys.stderr)
        return 1

    print_stats(stats)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
