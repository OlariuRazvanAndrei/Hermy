"""The /stats rules, on hand-made data and a fixed clock."""

from datetime import date, datetime, timedelta

from models import Checkin, Goal, ScreenTimeEntry
from services.dates import ROMANIA
from services.stats import compute_stats, mascot_mood, pretty_minutes

TODAY = date(2026, 12, 12)
NOON = datetime(2026, 12, 12, 12, 0, tzinfo=ROMANIA)
START = TODAY - timedelta(days=10)
GYM = Goal(id="1", title="Sala", type="activity", minutes=90, target=4, start_date=START)
INSTA = Goal(id="2", title="Insta", type="screen_limit", minutes=60, app="insta", start_date=START)


def day(offset: int) -> date:
    return TODAY - timedelta(days=offset)


def screen(offset: int, minutes: int, app: str = "insta") -> ScreenTimeEntry:
    return ScreenTimeEntry(date=day(offset), app=app, minutes=minutes)


def ticked(offset: int, goal_id: str = "1", done: bool = True) -> Checkin:
    return Checkin(goal_id=goal_id, date=day(offset), done=done)


def test_baseline_uses_first_six_past_days_and_reclaimed_needs_today():
    entries = [screen(d, 100 * d) for d in range(1, 9)]  # 8 past days: 100..800
    stats = compute_stats([], [], entries, NOON)
    # First 6 days with data are offsets 8..3 -> (800+700+600+500+400+300)/6 = 550
    assert stats.baseline_minutes == 550
    assert stats.reclaimed_minutes == 0  # no data today = unknown, not zero

    stats = compute_stats([], [], [*entries, screen(0, 200)], NOON)
    assert stats.screen_time_today_minutes == 200
    assert stats.reclaimed_minutes == 350


def test_reclaimed_never_negative_and_never_mixed_with_invested():
    stats = compute_stats([GYM], [ticked(0)], [screen(1, 60), screen(0, 300)], NOON)
    assert stats.reclaimed_minutes == 0
    assert stats.invested_minutes == 90


def test_activity_percent_and_streak():
    checkins = [ticked(1), ticked(2), ticked(4), ticked(3, done=False)]
    progress = compute_stats([GYM], checkins, [], NOON).goals[0]
    assert progress.percent == 75  # 3 done / target 4
    assert progress.streak_days == 2  # today not ticked yet -> count from yesterday: days 1, 2
    assert progress.done_today is False


def test_limit_streak_skips_days_without_data():
    entries = [screen(0, 30), screen(2, 59), screen(3, 61)]  # day 1 has no data
    progress = compute_stats([INSTA], [], entries, NOON).goals[0]
    assert progress.streak_days == 2
    assert progress.today_minutes == 30 and progress.percent == 50 and progress.done_today


def test_limit_day_with_data_for_other_apps_counts_as_zero():
    progress = compute_stats([INSTA], [], [screen(0, 30, app="youtube")], NOON).goals[0]
    assert progress.today_minutes == 0 and progress.done_today


def test_overall_streak():
    # Days 1 and 2 kept (gym), day 3 nothing, today still open.
    stats = compute_stats([GYM, INSTA], [ticked(1), ticked(2)], [], NOON)
    assert stats.streak_days == 2


def test_mascot_mood_order():
    base = dict(activities_total=2, activities_done=0, limits_respected=True, has_data_today=True,
                today_minutes=100, baseline_minutes=200, hour=12)
    assert mascot_mood(**base) == "neutral"
    assert mascot_mood(**{**base, "today_minutes": 300}) == "sad"
    assert mascot_mood(**{**base, "activities_done": 1}) == "happy"
    assert mascot_mood(**{**base, "activities_done": 2}) == "excited"
    assert mascot_mood(**{**base, "activities_done": 2, "limits_respected": False}) == "happy"
    assert mascot_mood(**{**base, "hour": 23}) == "sleepy"


def test_pretty_minutes():
    assert [pretty_minutes(m) for m in (45, 60, 135)] == ["45 min", "1h", "2h 15m"]
