"""Entry point: `uvicorn main:app --reload` (run from backend/). Interactive docs at /docs."""

from pathlib import Path

from dotenv import load_dotenv

# Load env files before anything reads os.getenv. backend/.env wins because
# load_dotenv never overrides a variable that is already set; Render sets real env vars, so both are optional.
here = Path(__file__).resolve().parent
load_dotenv(here / ".env")
load_dotenv(here.parent / ".env")

from fastapi import FastAPI, Request  # noqa: E402
from fastapi.responses import JSONResponse  # noqa: E402

from routers import checkins, goals, screen_time, stats  # noqa: E402
from services.errors import InvalidInputError, NotFoundError  # noqa: E402

app = FastAPI(title="Hermes API", description="Backend for the Hermes app. Contract: docs/api-contract.md")

app.include_router(goals.router)
app.include_router(checkins.router)
app.include_router(stats.router)
app.include_router(screen_time.router)
# TODO(R4): app.include_router(chat.router)


@app.exception_handler(NotFoundError)
def not_found(_: Request, error: NotFoundError) -> JSONResponse:
    return JSONResponse(status_code=404, content={"detail": str(error)})


@app.exception_handler(InvalidInputError)
def invalid_input(_: Request, error: InvalidInputError) -> JSONResponse:
    return JSONResponse(status_code=400, content={"detail": str(error)})


@app.get("/health", tags=["health"])
def health() -> dict[str, str]:
    """For the hosting provider (Render/Railway) and a quick 'is it up?' check."""
    return {"status": "ok"}
