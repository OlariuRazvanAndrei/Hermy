"""Checks that a running backend stores screen time in Supabase, not in memory (issue #11).

Usage (standard library only, any Python 3.10+):
    python scripts/smoke_test.py --base-url https://hermes-api-ijen.onrender.com
    python scripts/smoke_test.py --base-url http://localhost:8000

Steps:
1. /health, with a long timeout because Render's free plan sleeps.
2. Database mode: a request with a fake login token gets 401 only when Supabase checks it.
   The in-memory database can't check tokens and answers 200, so this tells the two apart
   without any extra endpoint.
3. Round trip: re-sends one existing screen time row unchanged (an upsert, so nothing changes)
   and reads it back. The team's data is never modified or deleted.
   If there is no row yet, it writes nothing unless --allow-test-row is given, which adds
   a 0-minute row for today under the app "hermes.smoke_test".
"""

import argparse
import json
import sys
import urllib.error
import urllib.request
from datetime import date

FAKE_TOKEN = "smoke-test-not-a-real-token"
TEST_APP = "hermes.smoke_test"
WAKE_UP_TIMEOUT_SECONDS = 90
REQUEST_TIMEOUT_SECONDS = 20


def call(base_url: str, method: str, path: str, body: object = None, token: str | None = None,
         timeout: int = REQUEST_TIMEOUT_SECONDS) -> tuple[int, object]:
    """Returns (status, parsed JSON or None). HTTP errors are returned, not raised."""
    data = json.dumps(body).encode() if body is not None else None
    request = urllib.request.Request(base_url + path, data=data, method=method)
    request.add_header("Content-Type", "application/json")
    if token:
        request.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            raw = response.read()
            return response.status, json.loads(raw) if raw else None
    except urllib.error.HTTPError as error:
        raw = error.read()
        try:
            return error.code, json.loads(raw) if raw else None
        except json.JSONDecodeError:
            return error.code, raw.decode(errors="replace")


def check_health(base_url: str) -> None:
    print("1. /health (can take up to 60 s if the server is asleep)...")
    status, body = call(base_url, "GET", "/health", timeout=WAKE_UP_TIMEOUT_SECONDS)
    if status != 200:
        fail(f"/health answered {status}: {body}")
    print("   OK")


def check_database_mode(base_url: str) -> None:
    print("2. Database mode...")
    status, body = call(base_url, "GET", "/goals", token=FAKE_TOKEN)
    if status == 401:
        print("   OK: Supabase (the fake token was rejected)")
        return
    if status == 200:
        fail("the backend uses the IN-MEMORY database: SUPABASE_URL / SUPABASE_KEY are missing or empty "
             "(on Render: Service -> Environment). Data is lost on every restart.")
    fail(f"unexpected answer {status}: {body}")


def pick_row_to_resend(base_url: str, allow_test_row: bool) -> dict:
    status, entries = call(base_url, "GET", "/screen-time?days=90")
    if status != 200:
        fail(f"GET /screen-time answered {status}: {entries}")
    if entries:
        row = entries[0]
        return {key: row[key] for key in ("date", "app", "minutes", "app_label") if row.get(key) is not None}
    if not allow_test_row:
        fail("no screen time rows yet, so there is nothing to re-send safely. "
             f"Re-run with --allow-test-row to add a 0-minute row for '{TEST_APP}' today.")
    return {"date": date.today().isoformat(), "app": TEST_APP, "minutes": 0, "app_label": "Smoke test"}


def check_round_trip(base_url: str, allow_test_row: bool) -> None:
    print("3. POST /screen-time, then GET it back...")
    row = pick_row_to_resend(base_url, allow_test_row)
    status, body = call(base_url, "POST", "/screen-time", body=[row])
    if status != 204:
        fail(f"POST /screen-time answered {status}: {body} (a 500 here usually means the "
             "screen_time table doesn't match backend/supabase/schema.sql, e.g. no app_label column)")
    status, entries = call(base_url, "GET", "/screen-time?days=90")
    saved = [e for e in entries or [] if e["date"] == row["date"] and e["app"] == row["app"]]
    if status != 200 or not saved or saved[0]["minutes"] != row["minutes"]:
        fail(f"the row was not read back: sent {row}, got {saved}")
    print(f"   OK: {row['app']} on {row['date']}, {row['minutes']} min")


def fail(message: str) -> None:
    print(f"   FAIL: {message}")
    sys.exit(1)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--base-url", required=True, help="e.g. https://hermes-api-ijen.onrender.com")
    parser.add_argument("--allow-test-row", action="store_true",
                        help=f"if there is no screen time yet, add a 0-minute row for '{TEST_APP}' today")
    args = parser.parse_args()
    base_url = args.base_url.rstrip("/")

    check_health(base_url)
    check_database_mode(base_url)
    check_round_trip(base_url, args.allow_test_row)
    print("All good: screen time is saved in Supabase. Double-check in Supabase -> Table Editor -> screen_time.")


if __name__ == "__main__":
    main()
