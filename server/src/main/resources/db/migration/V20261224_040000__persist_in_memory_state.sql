-- 서버와 워커의 메모리에 있어 다시 시작하면 사라지던 값을 옮긴다
CREATE TABLE question_history (
    id         UUID PRIMARY KEY,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    question   TEXT        NOT NULL,
    response   JSONB       NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_question_history_member_created ON question_history (member_id, created_at DESC);

CREATE TABLE external_recommendation (
    id             UUID PRIMARY KEY,
    category       VARCHAR(30) NOT NULL,
    major          TEXT,
    career_goal    TEXT        NOT NULL,
    recommended_on DATE        NOT NULL,
    picks          JSONB       NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL,
    updated_at     TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_external_recommendation_student
    ON external_recommendation (recommended_on, category, major, career_goal);

CREATE TABLE login_failure (
    address       TEXT    NOT NULL,
    student_id    TEXT    NOT NULL,
    failed_on     DATE    NOT NULL,
    failure_count INTEGER NOT NULL,
    PRIMARY KEY (failed_on, address, student_id)
);

CREATE TABLE admin_login_attempt (
    address           TEXT PRIMARY KEY,
    attempt_count     INTEGER     NOT NULL,
    last_attempted_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE crawl_run (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    finished_at TIMESTAMPTZ NOT NULL
);
