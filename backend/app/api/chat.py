from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.core.config import get_settings
from app.core.database import get_db
from app.core.logging import logger
from app.models import Conversation, ConversationFile, Message, User, utcnow
from app.schemas import ChatIn, ChatOut, ConversationDetail, ConversationOut, MessageOut
from app.services.ai_providers import AIProviderError, Attachment, ChatMessage, get_ai_provider
from app.services.features import DEFAULT_FILE_PROMPTS, FEATURES, FILE_FEATURES, Feature, build_system_prompt
from app.services.usage import get_usage, increment_usage

router = APIRouter(tags=["chat"])
settings = get_settings()


async def _own_conversation(db: AsyncSession, user: User, conv_id: int) -> Conversation:
    conv = await db.get(Conversation, conv_id)
    if conv is None or conv.user_id != user.id:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Suhbat topilmadi")
    return conv


MAX_FILE_BYTES = 10 * 1024 * 1024        # bitta fayl: 10 MB
MAX_CONV_FILES_BYTES = 15 * 1024 * 1024  # bitta suhbatdagi barcha fayllar: 15 MB


def _check_feature(user: User, code: str) -> Feature:
    feature = FEATURES.get(code)
    if feature is None:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, f"Noma'lum funksiya: {code}")
    if feature.premium_only and user.effective_plan != "premium":
        raise HTTPException(status.HTTP_402_PAYMENT_REQUIRED, "Bu funksiya faqat Premium uchun")
    return feature


async def _check_limit(db: AsyncSession, user: User) -> None:
    usage = await get_usage(db, user)
    if usage.remaining <= 0:
        raise HTTPException(
            status.HTTP_429_TOO_MANY_REQUESTS,
            "Kunlik limit tugadi. Ertaga qayta urinib ko'ring yoki Premiumga o'ting.",
        )


async def _get_or_create_conversation(
    db: AsyncSession, user: User, feature: Feature, conv_id: int | None, title: str
) -> Conversation:
    if conv_id is not None:
        return await _own_conversation(db, user, conv_id)
    title = title.strip().replace("\n", " ")
    conv = Conversation(user_id=user.id, feature=feature.code, title=title[:60] or "Yangi suhbat")
    db.add(conv)
    await db.flush()
    return conv


async def _complete_and_save(
    db: AsyncSession,
    user: User,
    feature: Feature,
    conv: Conversation,
    message: str,
    stored_text: str,
    options: dict[str, str],
) -> ChatOut:
    user_id = user.id  # rollback'dan keyin obyekt "eskirib" qolmasligi uchun oldindan olamiz

    history_rows = (
        await db.scalars(
            select(Message)
            .where(Message.conversation_id == conv.id)
            .order_by(Message.id.desc())
            .limit(settings.AI_MAX_HISTORY_MESSAGES)
        )
    ).all()
    files = (
        await db.scalars(
            select(ConversationFile).where(ConversationFile.conversation_id == conv.id).order_by(ConversationFile.id)
        )
    ).all()
    attachments = [Attachment(f.mime, f.data, f.filename) for f in files]

    prompt = [ChatMessage("system", build_system_prompt(feature, options))]
    prompt += [ChatMessage(m.role, m.content) for m in reversed(history_rows)]
    # Fayllar har safar oxirgi savolga biriktiriladi — AI hujjatni "eslab" qoladi
    prompt.append(ChatMessage("user", message, attachments))

    provider = get_ai_provider()
    try:
        reply_text = await provider.complete(prompt)
    except AIProviderError as e:
        logger.error("AI xatosi user=%s provider=%s: %s", user_id, provider.name, e)
        await db.rollback()
        if e.status in (429, 503):
            raise HTTPException(
                status.HTTP_503_SERVICE_UNAVAILABLE,
                "AI hozir juda band. Bir daqiqadan keyin qayta urinib ko'ring.",
            )
        raise HTTPException(status.HTTP_502_BAD_GATEWAY, "AI xizmati vaqtincha javob bermadi. Qayta urinib ko'ring.")

    db.add(Message(conversation_id=conv.id, role="user", content=stored_text))
    reply = Message(conversation_id=conv.id, role="assistant", content=reply_text or "…")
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


@router.post("/chat", response_model=ChatOut)
async def chat(data: ChatIn, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)) -> ChatOut:
    feature = _check_feature(user, data.feature)
    await _check_limit(db, user)
    conv = await _get_or_create_conversation(db, user, feature, data.conversation_id, data.message)
    return await _complete_and_save(db, user, feature, conv, data.message, data.message, data.options)


@router.post("/chat/file", response_model=ChatOut)
async def chat_with_file(
    feature: str = Form(...),
    message: str = Form(""),
    conversation_id: int | None = Form(None),
    file: UploadFile = File(...),
    user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> ChatOut:
    feat = _check_feature(user, feature)
    allowed = FILE_FEATURES.get(feat.code)
    if not allowed:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Bu bo'limga fayl biriktirib bo'lmaydi")

    mime = (file.content_type or "").lower()
    filename = (file.filename or "fayl")[:255]
    if mime not in allowed:
        raise HTTPException(status.HTTP_415_UNSUPPORTED_MEDIA_TYPE, "Bu fayl turi qo'llab-quvvatlanmaydi")
    data = await file.read(MAX_FILE_BYTES + 1)
    if len(data) > MAX_FILE_BYTES:
        raise HTTPException(status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, "Fayl juda katta (ko'pi bilan 10 MB)")
    if not data:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Fayl bo'sh")

    await _check_limit(db, user)
    conv = await _get_or_create_conversation(db, user, feat, conversation_id, filename)

    used = await db.scalar(
        select(func.coalesce(func.sum(ConversationFile.size), 0)).where(ConversationFile.conversation_id == conv.id)
    )
    if (used or 0) + len(data) > MAX_CONV_FILES_BYTES:
        raise HTTPException(
            status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            "Bu suhbatdagi fayllar hajmi chegaraga yetdi. Yangi suhbat oching.",
        )
    db.add(ConversationFile(conversation_id=conv.id, filename=filename, mime=mime, size=len(data), data=data))

    text = message.strip() or DEFAULT_FILE_PROMPTS.get(feat.code, "")
    stored = f"📎 {filename}\n{text}"
    return await _complete_and_save(db, user, feat, conv, text, stored, {})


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
    await db.execute(delete(ConversationFile).where(ConversationFile.conversation_id == conv.id))
    await db.execute(delete(Message).where(Message.conversation_id == conv.id))
    await db.delete(conv)
    await db.commit()


@router.delete("/conversations", status_code=status.HTTP_204_NO_CONTENT)
async def delete_all_conversations(user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)) -> None:
    conv_ids = select(Conversation.id).where(Conversation.user_id == user.id)
    await db.execute(delete(ConversationFile).where(ConversationFile.conversation_id.in_(conv_ids)))
    await db.execute(delete(Message).where(Message.conversation_id.in_(conv_ids)))
    await db.execute(delete(Conversation).where(Conversation.user_id == user.id))
    await db.commit()
