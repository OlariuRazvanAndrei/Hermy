"""/stats: everything the home screen and goal tabs display, already computed."""

from fastapi import APIRouter, Depends

from models import Stats
from services import stats as stats_service
from services.auth import current_user_id
from services.db import Db, get_db

router = APIRouter(prefix="/stats", tags=["stats"])


@router.get("")
def get_stats(user_id: str = Depends(current_user_id), db: Db = Depends(get_db)) -> Stats:
    return stats_service.get_stats(db, user_id)
