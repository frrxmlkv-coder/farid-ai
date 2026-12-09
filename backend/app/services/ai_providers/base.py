from abc import ABC, abstractmethod
from dataclasses import dataclass, field


@dataclass
class Attachment:
    mime: str  # application/pdf, image/jpeg ...
    data: bytes
    filename: str = "file"


@dataclass
class ChatMessage:
    role: str  # system | user | assistant
    content: str
    attachments: list[Attachment] = field(default_factory=list)


class AIProviderError(Exception):
    """AI provayderdan javob olib bo'lmadi (tarmoq, kalit, limit va h.k.).

    status — provayder qaytargan HTTP kod (429 = limit, 503 = band), bo'lmasa None.
    """

    def __init__(self, message: str, status: int | None = None) -> None:
        super().__init__(message)
        self.status = status


class AIProvider(ABC):
    """Barcha AI provayderlar uchun umumiy interfeys.

    Yangi provayder qo'shish: shu klassdan meros oling, `complete` ni yozing
    va `factory.py` dagi ro'yxatga qo'shing.
    """

    name: str = "base"

    @abstractmethod
    async def complete(self, messages: list[ChatMessage]) -> str:
        ...
