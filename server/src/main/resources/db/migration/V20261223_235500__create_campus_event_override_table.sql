CREATE TABLE campus_event_override (
    notice_id  UUID PRIMARY KEY REFERENCES notice (id) ON DELETE CASCADE,
    hidden     BOOLEAN      NOT NULL,
    buildings  JSONB        NOT NULL,
    updated_at TIMESTAMPTZ  NOT NULL,
    updated_by VARCHAR(255) NOT NULL
);
