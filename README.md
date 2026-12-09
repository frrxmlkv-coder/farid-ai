# Farid AI

Flutter (Android) + FastAPI + PostgreSQL asosidagi AI yordamchi ilovasi.
Arxitektura: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

## Holat (v0.3.0)

| Qism | Holati |
|---|---|
| Ro'yxatdan o'tish / kirish (email yoki telefon + parol) | ✅ ishlaydi |
| Avtomatik token yangilash, chiqish | ✅ |
| AI Chat, Writer, Tarjimon, Qisqartirish, Yordamchi, Coding, Math, Ta'lim | ✅ ishlaydi (bitta `/chat` endpoint, har biri o'z ko'rsatmasi bilan) |
| Suhbatlar tarixi, ochish, o'chirish, hammasini o'chirish | ✅ |
| Kunlik limit (server nazoratida), Free / Premium tariflari | ✅ |
| Profil: ism, til (uz/ru/en), mavzu, parolni o'zgartirish | ✅ |
| AI provayderni almashtirish (OpenAI-mos / Gemini / test) | ✅ `.env` orqali |
| PDF Assistant, AI Photo (rasm tahlili) — Premium | ✅ ishlaydi (fayl suhbatga biriktiriladi, keyingi savollarda ham hisobga olinadi) |
| AI Image (rasm yaratish), AI Voice | ⏳ "Tez kunda" — rasm yaratish Gemini bepul tarifida mavjud emas |
| Google orqali kirish, SMS, parolni tiklash | ⏳ 4-bosqich |
| Payme / Click to'lov | ⏳ 7-bosqich (Premium tugmasi hozir faol emas) |
| Admin panel | ⏳ 8-bosqich |
| Release imzolash (keystore) | ⏳ 10-bosqich |

## Kerakli dasturlar

- Flutter 3.27+ (Dart 3.6+) va Android Studio (Android SDK)
- Python 3.11+ **yoki** Docker Desktop
- (ixtiyoriy) PostgreSQL 16

## A. Backendni ishga tushirish

### Variant 1 — Docker (tavsiya etiladi, PostgreSQL bilan)
```bash
cd farid_ai
cp backend/.env.example backend/.env      # Windows: copy backend\.env.example backend\.env
# backend/.env ichida JWT_SECRET, ADMIN_PASSWORD va AI kalitini to'ldiring
docker compose up --build
```

### Variant 2 — Python (SQLite bilan tez sinov)
```bash
cd farid_ai/backend
python -m venv .venv
source .venv/bin/activate                 # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env                      # Windows: copy .env.example .env
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Tekshirish: brauzerda http://localhost:8000/health va API hujjati http://localhost:8000/docs

### Haqiqiy AI ulash (`backend/.env`)
```ini
# OpenAI
AI_PROVIDER=openai
OPENAI_API_KEY=sk-...
OPENAI_MODEL=gpt-4o-mini

# yoki Google Gemini
AI_PROVIDER=gemini
GEMINI_API_KEY=...
```
Kalit bo'lmasa server **test rejimida** ishlaydi va har bir javob `[Test rejimi]` bilan boshlanadi.
Kalitlar faqat serverda — APK ichida hech qanday maxfiy kalit yo'q.

### Backend testlari
```bash
cd farid_ai/backend
python -m pytest -q
```

## B. Flutter ilovani ishga tushirish

```bash
cd farid_ai
flutter pub get
dart run scripts/setup_android.dart       # android/ papkasini yaratadi va sozlaydi (bir marta)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

- **Emulyator**: `10.0.2.2` — kompyuteringizdagi `localhost`.
- **Haqiqiy telefon** (bir Wi-Fi tarmog'ida): kompyuter IP manzilini bering, masalan
  `--dart-define=API_BASE_URL=http://192.168.1.10:8000`

Flutter testlari: `flutter test tests/flutter`

## C. APK / AAB yig'ish

```bash
dart run scripts/build_apk.dart debug                                  # dist/Farid_AI-debug.apk
dart run scripts/build_apk.dart release https://api.sizning-domen.uz   # dist/Farid_AI.apk
dart run scripts/build_apk.dart aab     https://api.sizning-domen.uz   # dist/Farid_AI.aab (Google Play)
```

> Release APK hozircha debug kaliti bilan imzolanadi — telefonga o'rnatish uchun yetarli,
> lekin Google Play'ga yuklash uchun 10-bosqichda o'z keystore'ingiz ulanadi.
> Release build faqat `https://` backend bilan ishlaydi (Android http'ni bloklaydi).

## API qisqacha

| Metod | Yo'l | Tavsif |
|---|---|---|
| POST | `/api/v1/auth/register` | `{email?, phone?, password, full_name, language}` |
| POST | `/api/v1/auth/login` | `{login, password}` — login: email yoki telefon |
| POST | `/api/v1/auth/refresh` | `{refresh_token}` |
| GET/PATCH | `/api/v1/users/me` | profil |
| POST | `/api/v1/users/me/password` | parolni o'zgartirish |
| GET | `/api/v1/users/me/usage` | bugungi limit |
| POST | `/api/v1/chat` | `{message, conversation_id?, feature, options}` |
| GET | `/api/v1/conversations` | tarix |
| GET/DELETE | `/api/v1/conversations/{id}` | bitta suhbat |
| DELETE | `/api/v1/conversations` | hammasini o'chirish |
| GET | `/api/v1/plans` | tariflar |
