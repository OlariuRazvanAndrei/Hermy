"""The weekly summary (#16): the numbers on a hand-made week, and the chat without AI."""

from datetime import date, timedelta

from main import app
from models import Checkin, Goal, ScreenTimeEntry
from services.ai import get_ai
from services.chat import asks_for_weekly_summary
from services.weekly import compute_weekly, weekly_message

TODAY = date(2026, 12, 12)
START = TODAY - timedelta(days=20)
GYM = Goal(id="1", title="Sala", type="activity", minutes=60, target=12, start_date=START)
READING = Goal(id="2", title="Citit", type="activity", minutes=20, target=30, start_date=START)
INSTA = Goal(id="3", title="Insta", type="screen_limit", minutes=60, app="insta", start_date=START)


def day(offset: int) -> date:
    return TODAY - timedelta(days=offset)


def screen(offset: int, minutes: int, app: str = "insta") -> ScreenTimeEntry:
    return ScreenTimeEntry(date=day(offset), app=app, minutes=minutes)


def ticked(goal: Goal, offset: int, done: bool = True) -> Checkin:
    return Checkin(goal_id=goal.id, date=day(offset), done=done)


def test_week_numbers():
    # Baseline: the first 6 days with data (offsets 20..15) at 300 min. This week: 200 min a day, 4 days with data.
    entries = [screen(d, 300) for d in range(15, 21)] + [screen(d, 200) for d in (0, 1, 3, 6)]
    entries.append(screen(2, 30))  # a day under the Instagram limit, also with data
    checkins = [ticked(GYM, 0), ticked(GYM, 2), ticked(GYM, 4), ticked(GYM, 9), ticked(READING, 1, done=False)]

    summary = compute_weekly([GYM, READING, INSTA], checkins, entries, TODAY)

    assert summary.first_day == day(6) and summary.baseline_minutes == 300
    assert summary.reclaimed_minutes == 4 * 100 + 270  # days without data reclaim nothing
    assert summary.invested_minutes == 3 * 60  # day 9 is last week; "done: false" doesn't count
    assert summary.average_screen_minutes == (4 * 200 + 30) // 5
    gym, reading, insta = summary.goals
    assert (gym.kept_days, gym.known_days) == (3, 7)
    assert (reading.kept_days, reading.known_days) == (0, 7)
    assert (insta.kept_days, insta.known_days) == (1, 5)
    assert summary.best == gym and summary.worst == reading


def test_goal_started_mid_week_is_judged_only_on_its_days():
    late = Goal(id="4", title="Alergat", type="activity", minutes=30, target=5, start_date=day(1))
    summary = compute_weekly([late], [ticked(late, 0), ticked(late, 1)], [], TODAY)
    assert (summary.goals[0].kept_days, summary.goals[0].known_days) == (2, 2)
    assert summary.average_screen_minutes is None and summary.reclaimed_minutes == 0
    assert summary.worst is None


def test_message_without_ai():
    summary = compute_weekly([GYM, READING], [ticked(GYM, 0)], [], TODAY)
    message = weekly_message(summary)
    assert "investit 1h în tine" in message and "„Sala”: 1 din 7" in message and "„Citit”" in message
    assert "Încă n-ai niciun gol" in weekly_message(compute_weekly([], [], [], TODAY))


def test_chat_without_ai_answers_the_weekly_summary(client):
    app.dependency_overrides[get_ai] = lambda: None
    client.post("/goals", json={"title": "Sala", "type": "activity", "minutes": 60, "target": 3,
                                "unit": "sesiuni", "start_date": TODAY.isoformat()})
    reply = client.post("/chat", json={"text": "Rezumat săptămânal"}).json()
    assert reply["reply"].startswith("Săptămâna asta ai luat înapoi")


def test_weekly_request_detection():
    assert asks_for_weekly_summary("Rezumat săptămânal")
    assert asks_for_weekly_summary("cum a fost săptămâna?")
    assert not asks_for_weekly_summary("vreau la sală de 3 ori pe săptămână")
