ALTER TABLE member
    ADD COLUMN competency              JSONB,
    ADD COLUMN competency_total        INTEGER,
    ADD COLUMN competency_fetched_at   TIMESTAMPTZ,
    ADD COLUMN competency_consented_at TIMESTAMPTZ;
