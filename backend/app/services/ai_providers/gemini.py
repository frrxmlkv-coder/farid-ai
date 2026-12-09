import asyncio
import base64

import httpx

from app.services.ai_providers.base import AIProvider, AIProviderError, ChatMessage

GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"


class GeminiProvider(AIProvider):
    name = "gemini"

    def __init__(self, api_key: str, model: str, timeout: int) -> None:
        if not api_key:
            raise ValueError("GEMINI_API_KEY bo'sh")
        self.api_key = api_key
        self.model = model
        self.timeout = timeout

    async def complete(self, messages: list[ChatMessage]) -> str:
        system = "\n".join(m.content for m in messages if m.role == "system")
        contents = []
        for m in messages:
            if m.role == "system":
                continue
            parts: list[dict] = [
                {"inlineData": {"mimeType": a.mime, "data": base64.b64encode(a.data).decode("ascii")}}
                for a in m.attachments
            ]
            parts.append({"text": m.content})
            contents.append({"role": "model" if m.role == "assistant" else "user", "parts": parts})
        payload: dict = {"contents": contents}
        if system:
            payload["systemInstruction"] = {"parts": [{"text": system}]}

        # 503 (band) bo'lsa bir marta qisqa kutib qayta uriniladi
        r = None
        for attempt in range(2):
            try:
                async with httpx.AsyncClient(timeout=self.timeout) as client:
                    r = await client.post(
                        GEMINI_URL.format(model=self.model),
                        json=payload,
                        headers={"x-goog-api-key": self.api_key},
                    )
            except httpx.HTTPError as e:
                raise AIProviderError(f"Tarmoq xatosi: {e.__class__.__name__}") from e
            if r.status_code == 503 and attempt == 0:
                await asyncio.sleep(1.5)
                continue
            break

        if r.status_code != 200:
            raise AIProviderError(f"Gemini {r.status_code} qaytardi: {r.text[:300]}", status=r.status_code)
        try:
            parts = r.json()["candidates"][0]["content"]["parts"]
            return "".join(p.get("text", "") for p in parts).strip()
        except (KeyError, IndexError, ValueError) as e:
            raise AIProviderError("Gemini javobi kutilgan formatda emas") from e
