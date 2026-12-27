-- 관리자가 토큰을 보지 않고 기기를 고르게 한다. 이전 서버가 넣는 줄에도 값이 채워진다
ALTER TABLE push_device
    ADD COLUMN id         UUID        NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    ADD COLUMN created_at TIMESTAMPTZ NOT NULL DEFAULT now();
UPDATE push_device SET created_at = updated_at;
