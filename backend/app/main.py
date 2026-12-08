import time
import uuid
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from sqlalchemy import select

from app.api import auth, chat, plans, users
from app.core.config import get_settings
from app.core.database import SessionLocal, init_db
from app.core.logging import logger, setup_logging
from app.core.security import hash_password
from app.models import Plan, User
from app.services.ai_providers import get_ai_provider

settings = get_settings()
setup_logging(settings.is_production)

FREE_FEATURES = ["chat", "writer", "translator", "summarizer", "assistant", "coding", "math", "learning"]
PREMIUM_FEATURES = FREE_FEATURES + ["image", "photo", "voice", "pdf"]


async def seed() -> None:
    async with SessionLocal() as db:
        if await db.get(Plan, "free") is None:
            db.add(Plan(code="free", name="Bepul", daily_limit=settings.FREE_DAILY_LIMIT,
                        features=FREE_FEATURES, price_uzs=0))
        if await db.get(Plan, "premium") is None:
            db.add(Plan(code="premium", name="Premium", daily_limit=settings.PREMIUM_DAILY_LIMIT,
                        features=PREMIUM_FEATURES, price_uzs=49_000))

        if settings.ADMIN_EMAIL and settings.ADMIN_PASSWORD and not settings.ADMIN_PASSWORD.startswith("CHANGE_ME"):
            email = settings.ADMIN_EMAIL.lower()
            if await db.scalar(select(User).where(User.email == email)) is None:
                db.add(User(email=email, full_name="Administrator", role="admin", plan="premium",
                            password_hash=hash_password(settings.ADMIN_PASSWORD)))
                logger.info("Admin foydalanuvchi yaratildi: %s", email)
        await db.commit()


@asynccontextmanager
async def lifespan(_: FastAPI):
    if settings.is_production and settings.JWT_SECRET.startswith("CHANGE_ME"):
        raise RuntimeError("JWT_SECRET o'rnatilmagan — production rejimida ishga tushirib bo'lmaydi")
    await init_db()
    await seed()
    logger.info("Farid AI backend ishga tushdi. AI provayder: %s", get_ai_provider().name)
    yield


app = FastAPI(
    title="Farid AI API",
    version="0.1.0",
    lifespan=lifespan,
    docs_url=None if settings.is_production else "/docs",
    redoc_url=None,
)

if settings.cors_origins_list:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origins_list,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )


@app.middleware("http")
async def request_log(request: Request, call_next):
    request_id = uuid.uuid4().hex[:12]
    start = time.perf_counter()
    try:
        response = await call_next(request)
    except Exception:
        logger.exception("rid=%s %s %s — kutilmagan xato", request_id, request.method, request.url.path)
        return JSONResponse({"detail": "Serverda ichki xato", "request_id": request_id}, status_code=500)
    ms = (time.perf_counter() - start) * 1000
    logger.info("rid=%s %s %s %s %.0fms", request_id, request.method, request.url.path, response.status_code, ms)
    response.headers["X-Request-ID"] = request_id
    return response


@app.get("/health", tags=["system"])
async def health() -> dict:
    return {"status": "ok", "ai_provider": get_ai_provider().name}


API_PREFIX = "/api/v1"
app.include_router(auth.router, prefix=API_PREFIX)
app.include_router(users.router, prefix=API_PREFIX)
app.include_router(chat.router, prefix=API_PREFIX)
app.include_router(plans.router, prefix=API_PREFIX)
