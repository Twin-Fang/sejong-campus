CREATE TABLE notice_analysis (
    id           UUID PRIMARY KEY,
    notice_id    UUID         NOT NULL REFERENCES notice (id) ON DELETE CASCADE,
    content_hash VARCHAR(32)  NOT NULL,
    model        VARCHAR(100) NOT NULL,
    result       JSONB        NOT NULL,
    created_at   TIMESTAMPTZ  NOT NULL,
    updated_at   TIMESTAMPTZ  NOT NULL,
    CONSTRAINT uk_notice_analysis_notice_id UNIQUE (notice_id)
);
