from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.core.database import get_db
from app.core.security import hash_password, verify_password
from app.models import User
from app.schemas import ChangePasswordIn, UsageOut, UserOut, UserUpdate
from app.services.usage import get_usage

router = APIRouter(prefix="/users", tags=["users"])


def _out(user: User) -> UserOut:
    out = UserOut.model_validate(user)
    out.plan = user.effective_plan
    return out


@router.get("/me", response_model=UserOut)
async def me(user: User = Depends(get_current_user)) -> UserOut:
    return _out(user)


@router.patch("/me", response_model=UserOut)
async def update_me(
    data: UserUpdate, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)
) -> UserOut:
    if data.full_name is not None:
        user.full_name = data.full_name.strip()
    if data.language is not None:
        user.language = data.language
    await db.commit()
    await db.refresh(user)
    return _out(user)


@router.post("/me/password", status_code=status.HTTP_204_NO_CONTENT)
async def change_password(
    data: ChangePasswordIn, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)
) -> None:
    if not verify_password(data.old_password, user.password_hash):
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Eski parol noto'g'ri")
    user.password_hash = hash_password(data.new_password)
    await db.commit()


@router.get("/me/usage", response_model=UsageOut)
async def my_usage(user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)) -> UsageOut:
    return await get_usage(db, user)
