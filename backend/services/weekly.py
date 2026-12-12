"""The weekly summary (#16): what went well and what didn't in the last 7 days.

The numbers are computed here, like /stats (AGENTS.md rule 3). The AI only turns them into words in the chat;
without an AI, weekly_message() writes the summary itself.
compute_weekly() is a pure function (no database, no clock) so tests can feed it any week.
"""

from dataclasses import dataclass
from datetime import date, timedelta

from models import Checkin, Goal, ScreenTimeEntry
from services import checkins as checkin_service
from services import goals as goal_service
from services.dates import today_romania
from services.db import Db
from services.stats import BASELINE_DAYS, pretty_minutes

WEEK_DAYS = 7


@dataclass(frozen=True)
class GoalWeek:
    title: str
    type: str
    kept_days: int  # activity: days ticked; screen_limit: days with data under the limit
    known_days: int  # days the goal could be judged: active days (activity) or days with data (screen_limit)


@dataclass(frozen=True)
class WeeklySummary:
    first_day: date
    last_day: date  # today
    reclaimed_minutes: int  # measured by the phone, summed over the week
    invested_minutes: int  # declared via check-ins; never added to reclaimed_minutes
    average_screen_minutes: int | None  # None if the week has no screen time data
    baseline_minutes: int
    goals: list[GoalWeek]

    @property
    def best(self) -> GoalWeek | None:
        """The goal kept most often (by share of days), to praise first."""
        judged = [g for g in self.goals if g.known_days > 0 and g.kept_days > 0]
        return max(judged, key=lambda g: g.kept_days / g.known_days, default=None)

    @property
    def worst(self) -> GoalWeek | None:
        """The goal kept least often, to encourage. None if every goal was kept every day."""
        judged = [g for g in self.goals if g.known_days > 0 and g.kept_days < g.known_days]
        return min(judged, key=lambda g: g.kept_days / g.known_days, default=None)


def get_weekly(db: Db, user_id: str) -> WeeklySummary:
    goals = goal_service.list_goals(db, user_id)
    checkins = checkin_service.list_checkins(db, user_id)
    screen_time = [ScreenTimeEntry(**row) for row in db.list_screen_time(user_id)]
    return compute_weekly(goals, checkins, screen_time, today_romania())


def compute_weekly(
    goals: list[Goal], checkins: list[Checkin], screen_time: list[ScreenTimeEntry], today: date
) -> WeeklySummary:
    first_day = today - timedelta(days=WEEK_DAYS - 1)
    week = [first_day + timedelta(days=offset) for offset in range(WEEK_DAYS)]

    minutes_by_day: dict[date, int] = {}
    minutes_by_day_app: dict[tuple[date, str], int] = {}
    for entry in screen_time:
        minutes_by_day[entry.date] = minutes_by_day.get(entry.date, 0) + entry.minutes
        key = (entry.date, entry.app)
        minutes_by_day_app[key] = minutes_by_day_app.get(key, 0) + entry.minutes
    done = {(c.goal_id, c.date) for c in checkins if c.done}

    baseline = _baseline(minutes_by_day, today)
    days_with_data = [day for day in week if day in minutes_by_day]
    # Same rule as /stats, day by day: a day without data reclaims nothing (unknown, not zero).
    reclaimed = sum(max(0, baseline - minutes_by_day[day]) for day in days_with_data) if baseline else 0
    average = round(sum(minutes_by_day[d] for d in days_with_data) / len(days_with_data)) if days_with_data else None

    goal_weeks: list[GoalWeek] = []
    invested = 0
    for goal in goals:
        active_days = [day for day in week if day >= goal.start_date and (goal.end_date is None or day <= goal.end_date)]
        if goal.type == "screen_limit":
            used = [minutes_by_day_app.get((day, goal.app or ""), 0) for day in active_days if day in minutes_by_day]
            goal_weeks.append(GoalWeek(goal.title, goal.type, sum(m <= goal.minutes for m in used), len(used)))
        else:
            ticked = sum((goal.id, day) in done for day in active_days)
            invested += ticked * goal.minutes
            goal_weeks.append(GoalWeek(goal.title, goal.type, ticked, len(active_days)))

    return WeeklySummary(
        first_day=first_day,
        last_day=today,
        reclaimed_minutes=reclaimed,
        invested_minutes=invested,
        average_screen_minutes=average,
        baseline_minutes=baseline,
        goals=goal_weeks,
    )


def _baseline(minutes_by_day: dict[date, int], today: date) -> int:
    """Same as /stats: average of the first 6 days with data, without today."""
    past_days = sorted(day for day in minutes_by_day if day < today)[:BASELINE_DAYS]
    if not past_days:
        return 0
    return round(sum(minutes_by_day[day] for day in past_days) / len(past_days))


def describe(summary: WeeklySummary) -> str:
    """The week as plain text for the AI's system prompt."""
    lines = [
        f"Săptămâna {summary.first_day.isoformat()} – {summary.last_day.isoformat()} (azi inclus): "
        f"timp recâștigat {pretty_minutes(summary.reclaimed_minutes)}, "
        f"timp investit în tine {pretty_minutes(summary.invested_minutes)}."
    ]
    if summary.average_screen_minutes is not None:
        lines.append(
            f"Screen time mediu pe zi: {pretty_minutes(summary.average_screen_minutes)} "
            f"(media lui obișnuită: {pretty_minutes(summary.baseline_minutes)})."
        )
    for goal in summary.goals:
        kind = "zile bifate" if goal.type == "activity" else "zile sub limită"
        lines.append(f"- „{goal.title}”: {goal.kept_days} {kind} din {goal.known_days}")
    return "\n".join(lines)


def weekly_message(summary: WeeklySummary) -> str:
    """The summary written without AI: the numbers, the best goal, one encouragement."""
    if not summary.goals:
        return "Încă n-ai niciun gol, deci n-am ce rezuma. Hai să-ți alegem unul din viața reală!"
    parts = [
        f"Săptămâna asta ai luat înapoi {pretty_minutes(summary.reclaimed_minutes)} de la telefon "
        f"și ai investit {pretty_minutes(summary.invested_minutes)} în tine."
    ]
    if summary.best is not None:
        parts.append(f"Cel mai bine a mers „{summary.best.title}”: {summary.best.kept_days} din {summary.best.known_days} zile.")
    if summary.worst is not None and summary.worst != summary.best:
        parts.append(f"La „{summary.worst.title}” mai e loc de un pas mic săptămâna viitoare.")
    else:
        parts.append("Ține-o tot așa!")
    return " ".join(parts)
