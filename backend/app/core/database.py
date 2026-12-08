from collections.abc import AsyncIterator

from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine
from sqlalchemy.orm import DeclarativeBase
from sqlalchemy.pool import NullPool

from app.core.config import get_settings

settings = get_settings()

_is_sqlite = settings.DATABASE_URL.startswith("sqlite")
# SQLite faqat lokal sinov uchun; NullPool ulanishlarni event loop'lar orasida ulashmaydi.
engine = create_async_engine(
    settings.DATABASE_URL,
    echo=False,
    **({"poolclass": NullPool} if _is_sqlite else {"pool_pre_ping": True, "pool_size": 10, "max_overflow": 20}),
)
SessionLocal = async_sessionmaker(engine, expire_on_commit=False, class_=AsyncSession)


class Base(DeclarativeBase):
    pass


async def get_db() -> AsyncIterator[AsyncSession]:
    async with SessionLocal() as session:
        yield session


async def init_db() -> None:
    # 1-bosqich: jadvallarni avtomatik yaratish. 6-bosqichda Alembic migratsiyalariga o'tiladi.
    from app import models  # noqa: F401  (modellarni ro'yxatdan o'tkazish)

    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
