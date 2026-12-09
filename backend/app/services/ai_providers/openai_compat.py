import base64

import httpx

from app.services.ai_providers.base import AIProvider, AIProviderError, ChatMessage


class OpenAICompatibleProvider(AIProvider):
    """OpenAI Chat Completions formati: OpenAI, OpenRouter, Groq, DeepSeek, Together va boshqalar."""

    name = "openai"

    def __init__(self, api_key: str, base_url: str, model: str, timeout: int) -> None:
        if not api_key:
            raise ValueError("OPENAI_API_KEY bo'sh")
        self.api_key = api_key
        self.base_url = base_url.rstrip("/")
        self.model = model
        self.timeout = timeout

    @staticmethod
    def _format(m: ChatMessage) -> dict:
        if not m.attachments:
            return {"role": m.role, "content": m.content}
        content: list[dict] = [{"type": "text", "text": m.content}]
        for a in m.attachments:
            url = f"data:{a.mime};base64,{base64.b64encode(a.data).decode('ascii')}"
            if a.mime.startswith("image/"):
                content.append({"type": "image_url", "image_url": {"url": url}})
            else:
                content.append({"type": "file", "file": {"filename": a.filename, "file_data": url}})
        return {"role": m.role, "content": content}

    async def complete(self, messages: list[ChatMessage]) -> str:
        payload = {"model": self.model, "messages": [self._format(m) for m in messages]}
        headers = {"Authorization": f"Bearer {self.api_key}"}
        try:
            async with httpx.AsyncClient(timeout=self.timeout) as client:
                r = await client.post(f"{self.base_url}/chat/completions", json=payload, headers=headers)
        except httpx.HTTPError as e:
            raise AIProviderError(f"Tarmoq xatosi: {e.__class__.__name__}") from e

        if r.status_code != 200:
            raise AIProviderError(f"Provayder {r.status_code} qaytardi: {r.text[:300]}", status=r.status_code)
        try:
            return r.json()["choices"][0]["message"]["content"].strip()
        except (KeyError, IndexError, ValueError) as e:
            raise AIProviderError("Provayder javobi kutilgan formatda emas") from e
