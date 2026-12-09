from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.core.config import get_settings
from app.core.database import get_db
from app.core.logging import logger
from app.models import Conversation, Message, User, utcnow
from app.schemas import ChatIn, ChatOut, ConversationDetail, ConversationOut, MessageOut
from app.services.ai_providers import AIProviderError, ChatMessage, get_ai_provider
from app.services.features import FEATURES, build_system_prompt
from app.services.usage import get_usage, increment_usage

router = APIRouter(tags=["chat"])
settings = get_settings()


async def _own_conversation(db: AsyncSession, user: User, conv_id: int) -> Conversation:
    conv = await db.get(Conversation, conv_id)
    if conv is None or conv.user_id != user.id:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Suhbat topilmadi")
    return conv


@router.post("/chat", response_model=ChatOut)
async def chat(data: ChatIn, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)) -> ChatOut:
    feature = FEATURES.get(data.feature)
    if feature is None:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, f"Noma'lum funksiya: {data.feature}")
    if feature.premium_only and user.effective_plan != "premium":
        raise HTTPException(status.HTTP_402_PAYMENT_REQUIRED, "Bu funksiya faqat Premium uchun")

    usage = await get_usage(db, user)
    if usage.remaining <= 0:
        raise HTTPException(
            status.HTTP_429_TOO_MANY_REQUESTS,
            "Kunlik limit tugadi. Ertaga qayta urinib ko'ring yoki Premiumga o'ting.",
        )

    if data.conversation_id is not None:
        conv = await _own_conversation(db, user, data.conversation_id)
    else:
        title = data.message.strip().replace("\n", " ")
        conv = Conversation(user_id=user.id, feature=feature.code, title=title[:60] or "Yangi suhbat")
        db.add(conv)
        await db.flush()

    history_rows = (
        await db.scalars(
            select(Message)
            .where(Message.conversation_id == conv.id)
            .order_by(Message.id.desc())
            .limit(settings.AI_MAX_HISTORY_MESSAGES)
        )
    ).all()
    prompt = [ChatMessage("system", build_system_prompt(feature, data.options))]
    prompt += [ChatMessage(m.role, m.content) for m in reversed(history_rows)]
    prompt.append(ChatMessage("user", data.message))

    provider = get_ai_provider()
    try:
        reply_text = await provider.complete(prompt)
    except AIProviderError as e:
        logger.error("AI xatosi user=%s provider=%s: %s", user.id, provider.name, e)
        await db.rollback()
        if e.status in (429, 503):
            raise HTTPException(
                status.HTTP_503_SERVICE_UNAVAILABLE,
                "AI hozir juda band. Bir daqiqadan keyin qayta urinib ko'ring.",
            )
        raise HTTPException(status.HTTP_502_BAD_GATEWAY, "AI xizmati vaqtincha javob bermadi. Qayta urinib ko'ring.")

    db.add(Message(conversation_id=conv.id, role="user", content=data.message))
    reply = Message(conversation_id=conv.id, role="assistant", content=reply_text)
    db.add(reply)
    conv.updated_at = utcnow()
    await increment_usage(db, user)
    await db.commit()
    await db.refresh(reply)

    return ChatOut(
        conversation_id=conv.id,
        reply=MessageOut.model_validate(reply),
        usage=await get_usage(db, user),
        provider=provider.name,
    )


@router.get("/conversations", response_model=list[ConversationOut])
async def list_conversations(
    feature: str | None = None, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)
) -> list[Conversation]:
    q = select(Conversation).where(Conversation.user_id == user.id)
    if feature:
        q = q.where(Conversation.feature == feature)
    return list((await db.scalars(q.order_by(Conversation.updated_at.desc()).limit(200))).all())


@router.get("/conversations/{conv_id}", response_model=ConversationDetail)
async def get_conversation(
    conv_id: int, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)
) -> ConversationDetail:
    conv = await _own_conversation(db, user, conv_id)
    msgs = (await db.scalars(select(Message).where(Message.conversation_id == conv.id).order_by(Message.id))).all()
    return ConversationDetail(
        id=conv.id,
        title=conv.title,
        feature=conv.feature,
        created_at=conv.created_at,
        updated_at=conv.updated_at,
        messages=[MessageOut.model_validate(m) for m in msgs],
    )


@router.delete("/conversations/{conv_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_conversation(
    conv_id: int, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)
) -> None:
    conv = await _own_conversation(db, user, conv_id)
    await db.execute(delete(Message).where(Message.conversation_id == conv.id))
    await db.delete(conv)
    await db.commit()


@router.delete("/conversations", status_code=status.HTTP_204_NO_CONTENT)
async def delete_all_conversations(user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)) -> None:
    conv_ids = select(Conversation.id).where(Conversation.user_id == user.id)
    await db.execute(delete(Message).where(Message.conversation_id.in_(conv_ids)))
    await db.execute(delete(Conversation).where(Conversation.user_id == user.id))
    await db.commit()
