"""/goals: create, list, edit, delete. Routers only translate HTTP <-> service calls; the logic is in services/."""

from fastapi import APIRouter, Depends, Response

from models import Goal
from services import goals as goal_service
from services.auth import current_user_id
from services.db import Db, get_db

router = APIRouter(prefix="/goals", tags=["goals"])


@router.get("")
def list_goals(user_id: str = Depends(current_user_id), db: Db = Depends(get_db)) -> list[Goal]:
    return goal_service.list_goals(db, user_id)


@router.post("")
def create_goal(goal: Goal, user_id: str = Depends(current_user_id), db: Db = Depends(get_db)) -> Goal:
    return goal_service.create_goal(db, user_id, goal)


@router.put("/{goal_id}")
def update_goal(
    goal_id: str, goal: Goal, user_id: str = Depends(current_user_id), db: Db = Depends(get_db)
) -> Goal:
    return goal_service.update_goal(db, user_id, goal_id, goal)


@router.delete("/{goal_id}", status_code=204)
def delete_goal(goal_id: str, user_id: str = Depends(current_user_id), db: Db = Depends(get_db)) -> Response:
    goal_service.delete_goal(db, user_id, goal_id)
    return Response(status_code=204)
