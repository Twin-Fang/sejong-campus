CREATE TABLE notice_chunk (
    id          UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    notice_id   UUID        NOT NULL REFERENCES notice (id) ON DELETE CASCADE,
    chunk_index INTEGER     NOT NULL,
    content     TEXT        NOT NULL,
    embedding   VECTOR(768) NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uk_notice_chunk_notice_id_chunk_index UNIQUE (notice_id, chunk_index)
);
