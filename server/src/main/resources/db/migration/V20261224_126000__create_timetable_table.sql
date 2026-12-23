CREATE TABLE timetable (
    id           UUID PRIMARY KEY,
    member_id    UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    year         INTEGER      NOT NULL,
    term_code    VARCHAR(2)   NOT NULL,
    name         VARCHAR(20)  NOT NULL,
    lecture_keys JSONB        NOT NULL,
    created_at   TIMESTAMPTZ  NOT NULL,
    updated_at   TIMESTAMPTZ  NOT NULL
);
CREATE INDEX timetable_member_id_idx ON timetable (member_id);
