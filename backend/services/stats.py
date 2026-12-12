"""/stats: streaks, % of target, mascot state, reclaimed vs invested time.

All the math lives here so the app only displays it (AGENTS.md rule 3).
compute_stats() is a pure function (no database, no clock) so tests can feed it any data and any hour.
The rules mirror the app's mock (app/lib/services/api_service.dart) and docs/api-contract.md.
"""

from collections import defaultdict
from datetime import date, datetime, timedelta

from models import Checkin, Goal, GoalProgress, MascotState, ScreenTimeEntry, Stats
from services import checkins as checkin_service
from services import goals as goal_service
from services.dates import now_romania
from services.db import Db

BASELINE_DAYS = 6  # baseline = average of the first 6 days with data
SLEEPY_HOUR = 23
ONE_DAY = timedelta(days=1)


def get_stats(db: Db, user_id: str) -> Stats:
    goals = goal_service.list_goals(db, user_id)
    checkins = checkin_service.list_checkins(db, user_id)
    screen_time = [ScreenTimeEntry(**row) for row in db.list_screen_time(user_id)]
    return compute_stats(goals, checkins, screen_time, now_romania())


def compute_stats(
    goals: list[Goal],
    checkins: list[Checkin],
    screen_time: list[ScreenTimeEntry],
    now: datetime,  # in Romania's time zone
) -> Stats:
    data = _Data(goals, checkins, screen_time)
    today = now.date()

    screen_today = data.minutes_on(today)
    baseline = data.baseline(today)
    # No data today means "unknown", not "zero minutes used".
    reclaimed = max(0, baseline - screen_today) if data.has_data_on(today) else 0
    # Declared by the user. Never added to `reclaimed`: different metrics.
    invested = sum(g.minutes for g in goals if g.type == "activity" and data.done_on(g, today))

    progress = [data.progress(g, today) for g in goals]
    activities = [p for p in progress if p.type == "activity"]
    limits = [p for p in progress if p.type == "screen_limit"]
    mood = mascot_mood(
        activities_total=len(activities),
        activities_done=sum(p.done_today for p in activities),
        # A limit is broken only when we know it: no data yet is not a violation.
        limits_respected=all(p.today_minutes is None or p.today_minutes <= p.limit_minutes for p in limits),
        has_data_today=data.has_data_on(today),
        today_minutes=screen_today,
        baseline_minutes=baseline,
        hour=now.hour,
    )
    pending = ", ".join(p.title for p in activities if not p.done_today)

    return Stats(
        mascot_state=mood,
        mascot_message=_mascot_message(mood, reclaimed, invested, pending),
        streak_days=data.overall_streak(today),
        screen_time_today_minutes=screen_today,
        baseline_minutes=baseline,
        reclaimed_minutes=reclaimed,
        invested_minutes=invested,
        goals=progress,
    )


def mascot_mood(
    *,
    activities_total: int,
    activities_done: int,
    limits_respected: bool,
    has_data_today: bool,
    today_minutes: int,
    baseline_minutes: int,
    hour: int,
) -> MascotState:
    """Checked in this order (same as mascotMoodFor in the app's mock):
    sleepy: after 23:00 with no activity ticked today;
    excited: every activity ticked and every screen limit respected;
    happy: at least one activity ticked;
    sad: nothing ticked and screen time above the baseline;
    neutral: anything else.
    """
    if activities_done == 0 and hour >= SLEEPY_HOUR:
        return "sleepy"
    if activities_total > 0 and activities_done == activities_total and limits_respected:
        return "excited"
    if activities_done > 0:
        return "happy"
    if has_data_today and baseline_minutes > 0 and today_minutes > baseline_minutes:
        return "sad"
    return "neutral"


def pretty_minutes(minutes: int) -> str:
    """135 -> '2h 15m', like prettyMinutes in the app."""
    hours, mins = divmod(minutes, 60)
    if hours == 0:
        return f"{mins} min"
    if mins == 0:
        return f"{hours}h"
    return f"{hours}h {mins}m"


def _mascot_message(mood: MascotState, reclaimed: int, invested: int, pending: str) -> str:
    match mood:
        case "excited":
            return (
                f"Tot ce ți-ai propus azi e bifat! Ai recâștigat {pretty_minutes(reclaimed)} "
                f"și ai investit {pretty_minutes(invested)} în tine."
            )
        case "happy":
            return f"Bun început! Mai ai de bifat: {pending}."
        case "sad":
            return "Azi e mai mult ecran decât de obicei. Ce zici de o plimbare?"
        case "sleepy":
            return "Se face târziu și nu ai bifat nimic azi. Un pas mic și apoi somn ușor."
        case _:
            return "Mai e timp azi. Ce zici de o plimbare?"


class _Data:
    """Indexes the raw rows once, so each question below is a dictionary lookup."""

    def __init__(self, goals: list[Goal], checkins: list[Checkin], screen_time: list[ScreenTimeEntry]) -> None:
        self.goals = goals
        self.done: set[tuple[str, date]] = {(c.goal_id, c.date) for c in checkins if c.done}
        self.done_count: dict[str, list[date]] = defaultdict(list)
        for c in checkins:
            if c.done:
                self.done_count[c.goal_id].append(c.date)
        self.total_by_day: dict[date, int] = defaultdict(int)
        self.by_day_app: dict[tuple[date, str], int] = defaultdict(int)
        for e in screen_time:
            self.total_by_day[e.date] += e.minutes
            self.by_day_app[(e.date, e.app)] += e.minutes

    def has_data_on(self, day: date) -> bool:
        return day in self.total_by_day

    def minutes_on(self, day: date) -> int:
        return self.total_by_day.get(day, 0)

    def baseline(self, today: date) -> int:
        """Average of the first 6 days with data, without today (still running). 0 if no past day."""
        past_days = sorted(d for d in self.total_by_day if d < today)[:BASELINE_DAYS]
        if not past_days:
            return 0
        return round(sum(self.total_by_day[d] for d in past_days) / len(past_days))

    def done_on(self, goal: Goal, day: date) -> bool:
        return (goal.id, day) in self.done

    def limit_usage(self, goal: Goal, day: date) -> int | None:
        """Minutes in the goal's app. A day with data but not for this app is 0; a day with no data is None."""
        if not self.has_data_on(day):
            return None
        return self.by_day_app.get((day, goal.app), 0)

    def day_respected(self, day: date) -> bool:
        """At least one goal kept: an activity ticked, or a screen limit with data and under the limit."""
        for goal in self.goals:
            if day < goal.start_date:
                continue
            if goal.type == "screen_limit":
                used = self.limit_usage(goal, day)
                if used is not None and used <= goal.minutes:
                    return True
            elif self.done_on(goal, day):
                return True
        return False

    def overall_streak(self, today: date) -> int:
        """Days in a row with at least one goal kept. Today is still open, so an empty today doesn't break it."""
        if not self.goals:
            return 0
        first = min(g.start_date for g in self.goals)
        day = today if self.day_respected(today) else today - ONE_DAY
        streak = 0
        while day >= first and self.day_respected(day):
            streak += 1
            day -= ONE_DAY
        return streak

    def activity_streak(self, goal: Goal, today: date) -> int:
        """Days ticked in a row. If today isn't ticked yet, count from yesterday."""
        day = today if self.done_on(goal, today) else today - ONE_DAY
        streak = 0
        while day >= goal.start_date and self.done_on(goal, day):
            streak += 1
            day -= ONE_DAY
        return streak

    def limit_streak(self, goal: Goal, today: date) -> int:
        """Days under the limit, counted back until one over it. Days with no data neither count nor break it."""
        streak = 0
        day = today
        while day >= goal.start_date:
            used = self.limit_usage(goal, day)
            if used is not None and used > goal.minutes:
                break
            if used is not None:
                streak += 1
            day -= ONE_DAY
        return streak

    def progress(self, goal: Goal, today: date) -> GoalProgress:
        if goal.type == "screen_limit":
            used = self.limit_usage(goal, today)
            return GoalProgress(
                goal_id=goal.id or "",
                title=goal.title,
                type=goal.type,
                percent=0 if goal.minutes == 0 else min(100, (used or 0) * 100 // goal.minutes),
                streak_days=self.limit_streak(goal, today),
                done_today=used is not None and used <= goal.minutes,
                today_minutes=used,
                limit_minutes=goal.minutes,
            )
        # percent = done check-ins since the goal started / target
        done = sum(1 for d in self.done_count[goal.id] if d >= goal.start_date)
        return GoalProgress(
            goal_id=goal.id or "",
            title=goal.title,
            type=goal.type,
            percent=0 if goal.target == 0 else min(100, done * 100 // goal.target),
            streak_days=self.activity_streak(goal, today),
            done_today=self.done_on(goal, today),
        )
