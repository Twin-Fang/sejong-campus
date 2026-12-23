CREATE TABLE graduate_school (
    id           UUID PRIMARY KEY,
    name         TEXT        NOT NULL,
    content_hash TEXT        NOT NULL,
    result       JSONB       NOT NULL,
    checked_at   TIMESTAMPTZ NOT NULL,
    created_at   TIMESTAMPTZ NOT NULL,
    updated_at   TIMESTAMPTZ NOT NULL,
    CONSTRAINT uk_graduate_school_name UNIQUE (name)
);
