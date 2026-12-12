"""Who is calling? Used by every router as `user_id: str = Depends(current_user_id)`.

The app will send `Authorization: Bearer <Supabase token>` once login exists.
Until then the header is missing and everyone is DEMO_USER_ID (from .env, default "demo-user").
"""

import os

from fastapi import Depends, Header, HTTPException

from services.db import Db, SupabaseDb, get_db


def current_user_id(authorization: str | None = Header(default=None), db: Db = Depends(get_db)) -> str:
    if not authorization:
        return os.getenv("DEMO_USER_ID", "demo-user")
    token = authorization.removeprefix("Bearer ").strip()
    if not isinstance(db, SupabaseDb):
        return os.getenv("DEMO_USER_ID", "demo-user")  # in-memory mode can't check tokens
    user_id = db.user_id_from_token(token)
    if user_id is None:
        raise HTTPException(status_code=401, detail="Sesiunea a expirat. Intră din nou în cont.")
    return user_id
