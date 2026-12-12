import pytest
from fastapi.testclient import TestClient

from main import app
from services.db import MemoryDb, get_db


@pytest.fixture
def db() -> MemoryDb:
    return MemoryDb()


@pytest.fixture
def client(db: MemoryDb, monkeypatch: pytest.MonkeyPatch) -> TestClient:
    """An API client backed by a fresh in-memory database for every test."""
    monkeypatch.delenv("SUPABASE_URL", raising=False)
    app.dependency_overrides[get_db] = lambda: db
    yield TestClient(app)
    app.dependency_overrides.clear()
