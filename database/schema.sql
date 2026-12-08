-- Farid AI — PostgreSQL sxemasi (1-bosqich)
-- Backend birinchi ishga tushganda jadvallarni o'zi yaratadi.
-- Bu fayl Supabase yoki qo'lda o'rnatish uchun.

CREATE TABLE IF NOT EXISTS plans (
    code        VARCHAR(16) PRIMARY KEY,
    name        VARCHAR(64) NOT NULL,
    daily_limit INTEGER     NOT NULL,
    features    JSON        NOT NULL DEFAULT '[]',
    price_uzs   INTEGER     NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS users (
    id            SERIAL PRIMARY KEY,
    email         VARCHAR(255) UNIQUE,
    phone         VARCHAR(32)  UNIQUE,
    full_name     VARCHAR(120) NOT NULL DEFAULT '',
    password_hash VARCHAR(255) NOT NULL,
    role          VARCHAR(16)  NOT NULL DEFAULT 'user',
    plan          VARCHAR(16)  NOT NULL DEFAULT 'free',
    premium_until TIMESTAMPTZ,
    is_blocked    BOOLEAN      NOT NULL DEFAULT FALSE,
    language      VARCHAR(4)   NOT NULL DEFAULT 'uz',
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT users_login_present CHECK (email IS NOT NULL OR phone IS NOT NULL)
);

CREATE TABLE IF NOT EXISTS conversations (
    id         SERIAL PRIMARY KEY,
    user_id    INTEGER      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title      VARCHAR(200) NOT NULL DEFAULT 'Yangi suhbat',
    feature    VARCHAR(32)  NOT NULL DEFAULT 'chat',
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS ix_conversations_user ON conversations(user_id, updated_at DESC);

CREATE TABLE IF NOT EXISTS messages (
    id              SERIAL PRIMARY KEY,
    conversation_id INTEGER     NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    role            VARCHAR(16) NOT NULL,
    content         TEXT        NOT NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS ix_messages_conversation ON messages(conversation_id, id);

CREATE TABLE IF NOT EXISTS usage_daily (
    id             SERIAL PRIMARY KEY,
    user_id        INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    day            DATE    NOT NULL,
    requests_count INTEGER NOT NULL DEFAULT 0,
    CONSTRAINT uq_usage_user_day UNIQUE (user_id, day)
);

INSERT INTO plans (code, name, daily_limit, features, price_uzs) VALUES
 ('free', 'Bepul', 20,
  '["chat","writer","translator","summarizer","assistant","coding","math","learning"]', 0),
 ('premium', 'Premium', 500,
  '["chat","writer","translator","summarizer","assistant","coding","math","learning","image","photo","voice","pdf"]', 49000)
ON CONFLICT (code) DO NOTHING;
