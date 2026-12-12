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

Before the demo (see docs/demo-script.md, "Checklist backend"):
--check-ai  sends one chat message and fails if the mascot answered with the fallback text, i.e. the
            AI key or model is broken. It saves that message in the chat history, so run it BEFORE
            the reset SQL, never after the final seed.
--demo      checks that GET /stats shows exactly the numbers from the demo script (after seed_demo.py).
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
CHAT_TIMEOUT_SECONDS = 60  # same as the app: the AI may call tools 2-3 times
AI_CHECK_MESSAGE = "Salut! Cum stau azi?"
# Must match AI_DOWN_REPLY in backend/services/chat.py.
AI_DOWN_REPLY = "Am o mică pană de inspirație. Până îmi revin, bifează din Goluri și lasă telefonul jos!"

# The numbers docs/demo-script.md promises after `seed_demo.py --reset`.
EXPECTED_DEMO_STATS = {
    "mascot_state": "happy",
    "screen_time_today_minutes": 180,
    "baseline_minutes": 300,
    "reclaimed_minutes": 120,
    "invested_minutes": 60,
}
EXPECTED_DEMO_GOALS = {
    "Sală": {"percent": 62, "done_today": True},
    "Citit": {"percent": 40, "done_today": False},
    "Max 60 min Instagram": {"percent": 70, "today_minutes": 42, "limit_minutes": 60},
}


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


def check_ai(base_url: str) -> None:
    print("4. AI: one chat message (can take up to 60 s)...")
    status, reply = call(base_url, "POST", "/chat", body={"text": AI_CHECK_MESSAGE}, timeout=CHAT_TIMEOUT_SECONDS)
    if status != 200:
        fail(f"POST /chat answered {status}: {reply}")
    _, stats = call(base_url, "GET", "/stats")
    # Without a working AI the backend answers 200 anyway, with one of these fixed texts.
    if reply["reply"] in (AI_DOWN_REPLY, (stats or {}).get("mascot_message")):
        fail("the mascot answered WITHOUT the AI (fixed text). Check AI_API_KEY / AI_PROVIDER / AI_MODEL "
             "on Render and the error in Render -> Logs.")
    print(f"   OK: [{reply['mascot_state']}] {reply['reply']}")


def check_demo_numbers(base_url: str) -> None:
    print("5. Demo numbers in GET /stats...")
    status, stats = call(base_url, "GET", "/stats")
    if status != 200:
        fail(f"GET /stats answered {status}: {stats}")
    differences = [
        f"{field}: expected {expected}, got {stats.get(field)}"
        for field, expected in EXPECTED_DEMO_STATS.items()
        if stats.get(field) != expected
    ]
    goals = {goal["title"]: goal for goal in stats["goals"]}
    if set(goals) != set(EXPECTED_DEMO_GOALS):
        differences.append(f"goals: expected {sorted(EXPECTED_DEMO_GOALS)}, got {sorted(goals)}")
    for title, expected_fields in EXPECTED_DEMO_GOALS.items():
        for field, expected in expected_fields.items():
            if title in goals and goals[title].get(field) != expected:
                differences.append(f"{title} {field}: expected {expected}, got {goals[title].get(field)}")
    if differences:
        fail("the data is not the demo data. Run the reset SQL from scripts/README.md, then "
             "`python scripts/seed_demo.py --reset`.\n   - " + "\n   - ".join(differences))
    print("   OK: happy, 2h reclaimed (5h -> 3h), 1h invested, Sală 62%, Citit 40% open, Instagram 42/60")


def fail(message: str) -> None:
    print(f"   FAIL: {message}")
    sys.exit(1)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--base-url", required=True, help="e.g. https://hermes-api-ijen.onrender.com")
    parser.add_argument("--allow-test-row", action="store_true",
                        help=f"if there is no screen time yet, add a 0-minute row for '{TEST_APP}' today")
    parser.add_argument("--check-ai", action="store_true",
                        help="send one chat message and fail if the AI is not answering (writes chat history)")
    parser.add_argument("--demo", action="store_true", help="check the demo-script numbers in GET /stats")
    args = parser.parse_args()
    base_url = args.base_url.rstrip("/")
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")  # Romanian text on the Windows console

    check_health(base_url)
    check_database_mode(base_url)
    check_round_trip(base_url, args.allow_test_row)
    if args.check_ai:
        check_ai(base_url)
    if args.demo:
        check_demo_numbers(base_url)
    print("All good.")


if __name__ == "__main__":
    main()
