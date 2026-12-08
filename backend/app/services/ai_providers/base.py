from abc import ABC, abstractmethod
from dataclasses import dataclass


@dataclass
class ChatMessage:
    role: str  # system | user | assistant
    content: str


class AIProviderError(Exception):
    """AI provayderdan javob olib bo'lmadi (tarmoq, kalit, limit va h.k.)."""


class AIProvider(ABC):
    """Barcha AI provayderlar uchun umumiy interfeys.

    Yangi provayder qo'shish: shu klassdan meros oling, `complete` ni yozing
    va `factory.py` dagi ro'yxatga qo'shing.
    """

    name: str = "base"

    @abstractmethod
    async def complete(self, messages: list[ChatMessage]) -> str:
        ...
