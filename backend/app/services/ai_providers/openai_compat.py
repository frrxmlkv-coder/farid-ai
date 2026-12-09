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

    async def complete(self, messages: list[ChatMessage]) -> str:
        payload = {
            "model": self.model,
            "messages": [{"role": m.role, "content": m.content} for m in messages],
        }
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
