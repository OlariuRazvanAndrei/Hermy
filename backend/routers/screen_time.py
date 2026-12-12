"""/screen-time: the phone uploads usage per app; the Screen time screen reads it back."""

from fastapi import APIRouter, Depends, Query, Response

from models import ScreenTimeEntry
from services import screen_time as screen_time_service
from services.auth import current_user_id
from services.db import Db, get_db

router = APIRouter(prefix="/screen-time", tags=["screen-time"])


@router.get("")
def list_screen_time(
    days: int = Query(default=7, ge=1, le=90),
    user_id: str = Depends(current_user_id),
    db: Db = Depends(get_db),
) -> list[ScreenTimeEntry]:
    return screen_time_service.list_screen_time(db, user_id, days)


@router.post("", status_code=204)
def upload_screen_time(
    entries: list[ScreenTimeEntry], user_id: str = Depends(current_user_id), db: Db = Depends(get_db)
) -> Response:
    screen_time_service.save_screen_time(db, user_id, entries)
    return Response(status_code=204)
