import jwt
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.logging import logger
from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_token,
    hash_password,
    verify_password,
)
from app.models import User
from app.schemas import LoginIn, RefreshIn, RegisterIn, TokenOut

router = APIRouter(prefix="/auth", tags=["auth"])


def _tokens(user: User) -> TokenOut:
    return TokenOut(
        access_token=create_access_token(user.id, user.role),
        refresh_token=create_refresh_token(user.id),
    )


def _normalize_phone(phone: str | None) -> str | None:
    if not phone:
        return None
    digits = "".join(ch for ch in phone if ch.isdigit())
    return "+" + digits


@router.post("/register", response_model=TokenOut, status_code=status.HTTP_201_CREATED)
async def register(data: RegisterIn, db: AsyncSession = Depends(get_db)) -> TokenOut:
    email = data.email.lower() if data.email else None
    phone = _normalize_phone(data.phone)

    conds = []
    if email:
        conds.append(User.email == email)
    if phone:
        conds.append(User.phone == phone)
    if await db.scalar(select(User).where(or_(*conds))):
        raise HTTPException(status.HTTP_409_CONFLICT, "Bu email yoki telefon allaqachon ro'yxatdan o'tgan")

    user = User(
        email=email,
        phone=phone,
        full_name=data.full_name.strip(),
        password_hash=hash_password(data.password),
        language=data.language,
    )
    db.add(user)
    await db.commit()
    await db.refresh(user)
    logger.info("Yangi foydalanuvchi: id=%s", user.id)
    return _tokens(user)


@router.post("/login", response_model=TokenOut)
async def login(data: LoginIn, db: AsyncSession = Depends(get_db)) -> TokenOut:
    login_value = data.login.strip()
    if "@" in login_value:
        cond = User.email == login_value.lower()
    else:
        cond = User.phone == _normalize_phone(login_value)
    user = await db.scalar(select(User).where(cond))

    if user is None or not verify_password(data.password, user.password_hash):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Login yoki parol noto'g'ri")
    if user.is_blocked:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Hisobingiz bloklangan")
    return _tokens(user)


@router.post("/refresh", response_model=TokenOut)
async def refresh(data: RefreshIn, db: AsyncSession = Depends(get_db)) -> TokenOut:
    try:
        payload = decode_token(data.refresh_token, "refresh")
        user = await db.get(User, int(payload["sub"]))
    except (jwt.PyJWTError, KeyError, ValueError):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Refresh token yaroqsiz")
    if user is None or user.is_blocked:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Refresh token yaroqsiz")
    return _tokens(user)
