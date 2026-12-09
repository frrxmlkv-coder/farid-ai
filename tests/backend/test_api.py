"""Backend integratsion testlari.

Ishga tushirish (farid_ai/backend papkasidan):
    pip install -r requirements.txt
    python -m pytest ../tests/backend -q
"""

import os
import sys
import tempfile
from pathlib import Path

import pytest
import pytest_asyncio

_db = Path(tempfile.mkdtemp()) / "test.db"
os.environ.update(
    DATABASE_URL=f"sqlite+aiosqlite:///{_db}",
    AI_PROVIDER="mock",
    FREE_DAILY_LIMIT="2",
    JWT_SECRET="test-secret-test-secret-test-secret-123",
    ADMIN_EMAIL="",
)
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "backend"))

import httpx  # noqa: E402

from app.core.database import init_db  # noqa: E402
from app.main import app, seed  # noqa: E402

API = "/api/v1"


@pytest_asyncio.fixture
async def client():
    await init_db()
    await seed()
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as c:
        yield c


async def _register(c, email: str) -> dict:
    r = await c.post(f"{API}/auth/register", json={"email": email, "password": "parol12345", "full_name": "Test"})
    assert r.status_code == 201, r.text
    return {"Authorization": f"Bearer {r.json()['access_token']}"}


@pytest.mark.asyncio
async def test_health(client):
    r = await client.get("/health")
    assert r.status_code == 200 and r.json()["ai_provider"] == "mock"


@pytest.mark.asyncio
async def test_register_login_me(client):
    h = await _register(client, "ali@example.com")
    assert (await client.get(f"{API}/users/me", headers=h)).json()["plan"] == "free"

    dup = await client.post(f"{API}/auth/register", json={"email": "ali@example.com", "password": "parol12345"})
    assert dup.status_code == 409

    bad = await client.post(f"{API}/auth/login", json={"login": "ali@example.com", "password": "notogri123"})
    assert bad.status_code == 401
    ok = await client.post(f"{API}/auth/login", json={"login": "ALI@example.com", "password": "parol12345"})
    assert ok.status_code == 200


@pytest.mark.asyncio
async def test_chat_history_and_limit(client):
    h = await _register(client, "vali@example.com")

    r1 = await client.post(f"{API}/chat", json={"message": "Salom"}, headers=h)
    assert r1.status_code == 200, r1.text
    body = r1.json()
    assert body["reply"]["content"].startswith("[Test rejimi]")
    assert body["usage"]["remaining"] == 1
    conv_id = body["conversation_id"]

    r2 = await client.post(f"{API}/chat", json={"message": "Yana", "conversation_id": conv_id}, headers=h)
    assert r2.status_code == 200

    r3 = await client.post(f"{API}/chat", json={"message": "Uchinchi"}, headers=h)
    assert r3.status_code == 429  # FREE_DAILY_LIMIT=2

    detail = (await client.get(f"{API}/conversations/{conv_id}", headers=h)).json()
    assert [m["role"] for m in detail["messages"]] == ["user", "assistant", "user", "assistant"]

    assert (await client.delete(f"{API}/conversations/{conv_id}", headers=h)).status_code == 204
    assert (await client.get(f"{API}/conversations", headers=h)).json() == []


@pytest.mark.asyncio
async def test_cannot_read_others_conversation(client):
    h1 = await _register(client, "a1@example.com")
    h2 = await _register(client, "a2@example.com")
    conv_id = (await client.post(f"{API}/chat", json={"message": "sir"}, headers=h1)).json()["conversation_id"]
    assert (await client.get(f"{API}/conversations/{conv_id}", headers=h2)).status_code == 404


@pytest.mark.asyncio
async def test_requires_auth(client):
    assert (await client.post(f"{API}/chat", json={"message": "x"})).status_code == 401


@pytest.mark.asyncio
async def test_pdf_requires_premium(client):
    h = await _register(client, "pdf@example.com")
    r = await client.post(
        f"{API}/chat/file",
        data={"feature": "pdf", "message": "Tahlil qil"},
        files={"file": ("a.pdf", b"%PDF-1.4 test", "application/pdf")},
        headers=h,
    )
    assert r.status_code == 402


@pytest.mark.asyncio
async def test_photo_upload_for_premium(client):
    from sqlalchemy import update

    from app.core.database import SessionLocal
    from app.models import User

    h = await _register(client, "photo@example.com")
    async with SessionLocal() as db:
        await db.execute(update(User).where(User.email == "photo@example.com").values(plan="premium"))
        await db.commit()

    bad = await client.post(
        f"{API}/chat/file",
        data={"feature": "photo"},
        files={"file": ("a.txt", b"hello", "text/plain")},
        headers=h,
    )
    assert bad.status_code == 415

    ok = await client.post(
        f"{API}/chat/file",
        data={"feature": "photo"},
        files={"file": ("rasm.png", b"\x89PNG fake", "image/png")},
        headers=h,
    )
    assert ok.status_code == 200, ok.text
    body = ok.json()
    assert "(+1 ta fayl)" in body["reply"]["content"]

    # Keyingi savolda fayl yana AI'ga yuboriladi (mock buni ko'rsatadi)
    follow = await client.post(
        f"{API}/chat", json={"message": "Yana?", "conversation_id": body["conversation_id"], "feature": "photo"}, headers=h
    )
    assert follow.status_code == 200
    assert "(+1 ta fayl)" in follow.json()["reply"]["content"]
