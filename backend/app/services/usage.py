from datetime import datetime, timezone

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import Plan, UsageDaily, User
from app.schemas import UsageOut


def today_utc():
    return datetime.now(timezone.utc).date()


async def get_daily_limit(db: AsyncSession, plan_code: str) -> int:
    plan = await db.get(Plan, plan_code)
    return plan.daily_limit if plan else 0


async def get_usage(db: AsyncSession, user: User) -> UsageOut:
    plan = user.effective_plan
    limit = await get_daily_limit(db, plan)
    row = await db.scalar(
        select(UsageDaily).where(UsageDaily.user_id == user.id, UsageDaily.day == today_utc())
    )
    used = row.requests_count if row else 0
    return UsageOut(plan=plan, used_today=used, daily_limit=limit, remaining=max(limit - used, 0))


async def increment_usage(db: AsyncSession, user: User) -> None:
    """Muvaffaqiyatli AI javobidan keyin hisoblagichni oshiradi (commit chaqiruvchida)."""
    row = await db.scalar(
        select(UsageDaily)
        .where(UsageDaily.user_id == user.id, UsageDaily.day == today_utc())
        .with_for_update()
    )
    if row is None:
        db.add(UsageDaily(user_id=user.id, day=today_utc(), requests_count=1))
    else:
        row.requests_count += 1
