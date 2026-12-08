from functools import lru_cache

from app.core.config import get_settings
from app.core.logging import logger
from app.services.ai_providers.base import AIProvider
from app.services.ai_providers.gemini import GeminiProvider
from app.services.ai_providers.mock import MockProvider
from app.services.ai_providers.openai_compat import OpenAICompatibleProvider


@lru_cache
def get_ai_provider() -> AIProvider:
    s = get_settings()
    name = s.AI_PROVIDER.lower()
    try:
        if name == "openai":
            return OpenAICompatibleProvider(s.OPENAI_API_KEY, s.OPENAI_BASE_URL, s.OPENAI_MODEL, s.AI_TIMEOUT_SECONDS)
        if name == "gemini":
            return GeminiProvider(s.GEMINI_API_KEY, s.GEMINI_MODEL, s.AI_TIMEOUT_SECONDS)
    except ValueError as e:
        logger.warning("AI provayder '%s' sozlanmagan (%s) — test rejimiga o'tildi", name, e)
        return MockProvider()
    if name != "mock":
        logger.warning("Noma'lum AI_PROVIDER='%s' — test rejimiga o'tildi", name)
    return MockProvider()
