"""/chat: talking to the mascot, and /chat/goal-draft: free text -> goal for the "Adaugă gol" form."""

from fastapi import APIRouter, Depends

from models import ChatMessage, ChatReply, ChatRequest, Goal, GoalDraftRequest
from services import chat as chat_service
from services.ai import AiClient, get_ai
from services.auth import current_user_id
from services.db import Db, get_db

router = APIRouter(prefix="/chat", tags=["chat"])


@router.get("", response_model_exclude_none=True)
def get_history(user_id: str = Depends(current_user_id), db: Db = Depends(get_db)) -> list[ChatMessage]:
    return chat_service.get_history(db, user_id)


@router.post("")
def send_message(
    request: ChatRequest,
    user_id: str = Depends(current_user_id),
    db: Db = Depends(get_db),
    ai: AiClient | None = Depends(get_ai),
) -> ChatReply:
    return chat_service.send_message(db, ai, user_id, request.text)


@router.post("/goal-draft")
def draft_goal(
    request: GoalDraftRequest, _: str = Depends(current_user_id), ai: AiClient | None = Depends(get_ai)
) -> Goal:
    return chat_service.draft_goal(ai, request.text)
