from datetime import datetime

from pydantic import BaseModel, ConfigDict, EmailStr, Field, model_validator


class RegisterIn(BaseModel):
    email: EmailStr | None = None
    phone: str | None = Field(default=None, pattern=r"^\+?\d{9,15}$")
    password: str = Field(min_length=8, max_length=128)
    full_name: str = Field(default="", max_length=120)
    language: str = Field(default="uz", pattern=r"^(uz|ru|en)$")

    @model_validator(mode="after")
    def need_login(self) -> "RegisterIn":
        if not self.email and not self.phone:
            raise ValueError("email yoki telefon raqam kerak")
        return self


class LoginIn(BaseModel):
    login: str = Field(min_length=3, description="email yoki telefon")
    password: str


class RefreshIn(BaseModel):
    refresh_token: str


class TokenOut(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    email: str | None
    phone: str | None
    full_name: str
    role: str
    plan: str
    premium_until: datetime | None
    language: str
    created_at: datetime


class UserUpdate(BaseModel):
    full_name: str | None = Field(default=None, max_length=120)
    language: str | None = Field(default=None, pattern=r"^(uz|ru|en)$")


class ChangePasswordIn(BaseModel):
    old_password: str
    new_password: str = Field(min_length=8, max_length=128)


class UsageOut(BaseModel):
    plan: str
    used_today: int
    daily_limit: int
    remaining: int


class ChatIn(BaseModel):
    message: str = Field(min_length=1, max_length=8000)
    conversation_id: int | None = None
    feature: str = "chat"
    options: dict[str, str] = Field(default_factory=dict)


class MessageOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    role: str
    content: str
    created_at: datetime


class ChatOut(BaseModel):
    conversation_id: int
    reply: MessageOut
    usage: UsageOut
    provider: str


class ConversationOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    title: str
    feature: str
    created_at: datetime
    updated_at: datetime


class ConversationDetail(ConversationOut):
    messages: list[MessageOut]


class PlanOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    code: str
    name: str
    daily_limit: int
    features: list[str]
    price_uzs: int
