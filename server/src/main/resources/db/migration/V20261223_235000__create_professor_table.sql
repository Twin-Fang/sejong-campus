CREATE TABLE professor (
    id             UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    name           TEXT        NOT NULL,
    position       TEXT        NOT NULL,
    department     TEXT        NOT NULL,
    major          TEXT        NOT NULL,
    research_field TEXT        NOT NULL,
    office         TEXT        NOT NULL,
    degree         TEXT        NOT NULL,
    homepage_url   TEXT,
    source_url     TEXT        NOT NULL,
    embedding      VECTOR(768) NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
