# Farid AI — Texnik arxitektura

## 1. Umumiy sxema

```
┌──────────────────────┐      HTTPS + JWT       ┌───────────────────────────┐
│  Flutter Android app │ ─────────────────────▶ │  FastAPI backend (API GW) │
│  (lib/)              │ ◀───────────────────── │  backend/app              │
└──────────────────────┘                        │  ├─ auth (JWT, bcrypt)    │
                                                │  ├─ limitlar / tariflar   │
┌──────────────────────┐      HTTPS + JWT       │  ├─ chat tarixi           │
│  Admin panel (web)   │ ─────────────────────▶ │  ├─ AI provayder moduli ──┼──▶ OpenAI / Gemini / ...
│  admin_panel/        │   (role = admin)       │  ├─ to'lov (Payme/Click)  │
└──────────────────────┘                        │  └─ loglar                │
                                                └────────────┬──────────────┘
                                                             │ SQLAlchemy (async)
                                                     ┌───────▼────────┐
                                                     │  PostgreSQL    │
                                                     └────────────────┘
```

**Asosiy qoida:** AI API kalitlari faqat serverdagi `.env` faylida turadi. APK ichida
hech qanday maxfiy kalit yo'q — ilova faqat o'z backendimiz bilan JWT orqali gaplashadi.

## 2. Tanlangan texnologiyalar

| Qatlam | Texnologiya | Nima uchun |
|---|---|---|
| Mobil | Flutter 3.x (Dart 3) | Bitta kod bazasi, tez UI, Play Market uchun AAB |
| State | `provider` | Sodda, rasmiy tavsiya etilgan, kam boilerplate |
| HTTP | `http` | Yengil; streaming kerak bo'lsa keyin `dio`ga o'tish mumkin |
| Token saqlash | `flutter_secure_storage` | Android Keystore orqali shifrlangan |
| Backend | Python 3.11+ FastAPI | Async, avtomatik OpenAPI hujjat, tez ishlab chiqish |
| ORM | SQLAlchemy 2 (async) | PostgreSQL va (dev uchun) SQLite |
| Ma'lumotlar bazasi | PostgreSQL 16 | Ishonchli, Supabase bilan ham mos |
| Auth | JWT (PyJWT) + bcrypt | Stateless, admin roli server tomonida tekshiriladi |
| AI | Provayder interfeysi (`AIProvider`) | OpenAI-mos API, Gemini, yoki test (mock) — `.env` orqali almashtiriladi |
| To'lov | Payme / Click backend interfeyslari | 7-bosqichda; kalit bo'lmasa test rejimi |
| Deploy | Docker + docker-compose | Bitta buyruq bilan backend + Postgres |

## 3. Papkalar tuzilishi

```
farid_ai/
├── android/            # `scripts/setup_android.sh` orqali `flutter create` yaratadi
├── lib/                # Flutter kodi
│   ├── main.dart
│   ├── app.dart
│   ├── config/         # API manzili, konstantalar
│   ├── core/           # tema, lokalizatsiya, xatolar
│   ├── models/         # User, Conversation, Message, Usage
│   ├── services/       # ApiClient, AuthService, ChatService
│   ├── providers/      # AuthProvider, ChatProvider, SettingsProvider
│   ├── screens/        # splash, auth, home, chat, history, profile, premium, settings
│   └── widgets/        # qayta ishlatiladigan UI bloklar
├── assets/             # rasmlar, ikonalar, shriftlar
├── backend/
│   ├── app/
│   │   ├── main.py             # FastAPI ilova, middleware, loglar
│   │   ├── core/               # config, db, security, logging
│   │   ├── models/             # SQLAlchemy modellari
│   │   ├── schemas/            # Pydantic sxemalar
│   │   ├── api/                # auth, chat, users, plans routerlari
│   │   └── services/
│   │       ├── ai_providers/   # base, openai_compat, gemini, mock, factory
│   │       └── usage.py        # kunlik limit nazorati
│   ├── requirements.txt
│   ├── Dockerfile
│   └── .env.example
├── admin_panel/        # 8-bosqich
├── database/           # schema.sql (PostgreSQL uchun toza SQL)
├── docs/               # arxitektura, yo'riqnomalar
├── tests/backend/      # pytest testlari
├── scripts/            # setup va build skriptlari
└── docker-compose.yml
```

## 4. Ma'lumotlar modeli (1-bosqich)

- `users` — id, email, phone, full_name, password_hash, role (`user`/`admin`), plan (`free`/`premium`), premium_until, is_blocked, language, created_at
- `plans` — code, name, daily_limit, features (JSON), price_uzs
- `conversations` — id, user_id, title, feature (`chat`, `writer`, ...), created_at, updated_at
- `messages` — id, conversation_id, role (`user`/`assistant`), content, tokens, created_at
- `usage_daily` — user_id, day, requests_count (unique user_id+day)
- `payments` — 7-bosqichda

## 5. Xavfsizlik

- Parollar bcrypt bilan xeshlanadi.
- Access token (JWT, 30 daqiqa) + refresh token (30 kun).
- Har bir AI so'rovdan oldin server: foydalanuvchi bloklanmaganmi, tarif funksiyaga ruxsat beradimi, kunlik limit tugamaganmi — tekshiradi.
- Admin endpointlari `role == admin` ni serverda tekshiradi.
- CORS faqat `.env`dagi domenlarga.
- Har bir so'rov `request_id` bilan loglanadi.

## 6. Funksiyalar va tariflar

| Funksiya | Free | Premium | Holati (1-bosqich) |
|---|---|---|---|
| AI Chat | ✓ | ✓ | **Ishlaydi** |
| AI Writer | ✓ | ✓ | Backend tayyor (system prompt), UI 3-bosqichda |
| AI Translator | ✓ | ✓ | Backend tayyor, UI 3-bosqichda |
| AI Summarizer | ✓ | ✓ | Backend tayyor, UI 3-bosqichda |
| AI Coding / Math / Learning / Assistant | ✓ | ✓ | Backend tayyor, UI 3-bosqichda |
| AI Image | — | ✓ | 5-bosqich |
| AI Photo | — | ✓ | 5-bosqich |
| AI Voice | — | ✓ | 5-bosqich |
| PDF Assistant | — | ✓ | 5-bosqich |

Ilovada hali tayyor bo'lmagan bo'limlar "Tez kunda" belgisi bilan ko'rsatiladi va bosilganda
buni aniq aytadi — soxta ishlaydigan tugma yo'q.

## 7. Bosqichlar rejasi

1. ✅ Arxitektura + ishga tushadigan birinchi versiya (auth, chat, tarix, limitlar)
2. UI/UX: animatsiyalar, ikonka, splash, to'liq dizayn tizimi
3. Matnga asoslangan barcha funksiyalar UI (Writer, Translator, Summarizer, Coding, Math, Learning, Assistant)
4. Backend kengaytmasi: Google login, telefon (SMS) orqali kirish, parol tiklash (email)
5. AI Image / Photo / Voice / PDF
6. Ma'lumotlar bazasi migratsiyalari (Alembic)
7. Premium + Payme/Click (test rejimi bilan)
8. Admin panel
9. Testlar va xavfsizlik tekshiruvi
10. Release APK / AAB, imzolash, Play Market
