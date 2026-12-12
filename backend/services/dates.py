"""'Today' means the day in Romania, not the server's UTC day (docs/api-contract.md)."""

from datetime import date, datetime
from zoneinfo import ZoneInfo

ROMANIA = ZoneInfo("Europe/Bucharest")  # needs the tzdata package on Windows


def now_romania() -> datetime:
    return datetime.now(ROMANIA)


def today_romania() -> date:
    return now_romania().date()
