CREATE TABLE credit_wallet (
    member_id UUID    PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    paid      INTEGER NOT NULL DEFAULT 0 CHECK (paid >= 0),
    earned    INTEGER NOT NULL DEFAULT 0 CHECK (earned >= 0)
);

CREATE TABLE credit_history (
    id            UUID PRIMARY KEY,
    member_id     UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    type          VARCHAR(255) NOT NULL,
    paid_amount   INTEGER      NOT NULL,
    earned_amount INTEGER      NOT NULL,
    balance       INTEGER      NOT NULL,
    reason        VARCHAR(255),
    handled_by    VARCHAR(255),
    created_at    TIMESTAMPTZ  NOT NULL,
    updated_at    TIMESTAMPTZ  NOT NULL
);

CREATE INDEX idx_credit_history_member ON credit_history (member_id, created_at DESC);

-- 탈퇴하고 다시 가입해도 가입 크레딧을 또 받지 못하게 남긴다. 학번은 알아볼 수 없게 바꾼 값이다
CREATE TABLE signup_credit_grant (
    student_hash VARCHAR(64) PRIMARY KEY
);
