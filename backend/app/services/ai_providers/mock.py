from app.services.ai_providers.base import AIProvider, ChatMessage


class MockProvider(AIProvider):
    """API kaliti bo'lmaganda ishlatiladigan test provayderi.

    Javoblar har doim "[Test rejimi]" bilan boshlanadi — foydalanuvchi buni
    haqiqiy AI javobi deb o'ylamasligi uchun.
    """

    name = "mock"

    async def complete(self, messages: list[ChatMessage]) -> str:
        last_user = next((m.content for m in reversed(messages) if m.role == "user"), "")
        preview = last_user if len(last_user) <= 200 else last_user[:200] + "…"
        return (
            "[Test rejimi] Haqiqiy AI ulanmagan. Serverdagi .env faylida AI_PROVIDER va "
            "API kalitini sozlang.\n\nSizning xabaringiz: " + preview
        )
