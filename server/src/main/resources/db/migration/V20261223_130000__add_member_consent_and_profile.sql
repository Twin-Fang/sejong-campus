ALTER TABLE member RENAME COLUMN department TO major;
ALTER TABLE member
    ADD COLUMN enrollment_status VARCHAR(255),
    ADD COLUMN consented_at      TIMESTAMPTZ,
    ADD COLUMN career_goal       VARCHAR(100) NOT NULL DEFAULT '',
    ADD COLUMN gpa               NUMERIC(3, 2),
    ADD COLUMN language          JSONB,
    ADD COLUMN second_major      JSONB;
