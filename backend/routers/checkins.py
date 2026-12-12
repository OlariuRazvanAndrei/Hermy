"""/checkin: the manual daily check-in (the same thing the mascot does in chat)."""

from fastapi import APIRouter, Depends

from models import Checkin
from services import checkins as checkin_service
from services.auth import current_user_id
from services.db import Db, get_db

router = APIRouter(prefix="/checkin", tags=["checkin"])


@router.get("")
def list_checkins(
    goal_id: str | None = None, user_id: str = Depends(current_user_id), db: Db = Depends(get_db)
) -> list[Checkin]:
    return checkin_service.list_checkins(db, user_id, goal_id)


@router.post("")
def save_checkin(checkin: Checkin, user_id: str = Depends(current_user_id), db: Db = Depends(get_db)) -> Checkin:
    return checkin_service.save_checkin(db, user_id, checkin)
