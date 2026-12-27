-- 신청서로 참석을 받는 행사. 줄이 없으면 참석하는지만 묻거나 묻지 않는 행사다. fee_amount가 비어 있으면 참가비를 받지 않는다
CREATE TABLE club_event_form (
    event_id           UUID PRIMARY KEY REFERENCES club_event (id) ON DELETE CASCADE,
    questions          JSONB   NOT NULL,
    fee_amount         INT,
    fee_bank           VARCHAR(20),
    fee_account_number VARCHAR(30),
    fee_account_holder VARCHAR(20),
    fee_until          TIMESTAMPTZ,
    fee_receipt        BOOLEAN NOT NULL,
    -- 내지 않은 사람에게 마지막으로 다시 알린 날
    fee_reminded_on    DATE,
    CHECK (fee_amount IS NULL OR (fee_amount > 0 AND fee_bank IS NOT NULL AND fee_account_number IS NOT NULL
        AND fee_account_holder IS NOT NULL AND fee_until IS NOT NULL))
);

-- 답은 탈퇴하면 함께 지운다. 동아리에서만 빠지면 남긴다
CREATE TABLE club_event_application (
    id           UUID PRIMARY KEY,
    event_id     UUID        NOT NULL REFERENCES club_event (id) ON DELETE CASCADE,
    member_id    UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    answers      JSONB       NOT NULL,
    submitted_at TIMESTAMPTZ NOT NULL,
    UNIQUE (event_id, member_id)
);
CREATE INDEX idx_club_event_application_member ON club_event_application (member_id);

-- 참가비 기록. 탈퇴해도 회계에 쓰는 이름, 금액, 상태, 확인한 때는 남긴다. id는 그 사람의 신청과 같다
CREATE TABLE club_event_payment (
    id           UUID PRIMARY KEY,
    event_id     UUID        NOT NULL REFERENCES club_event (id) ON DELETE CASCADE,
    member_id    UUID        REFERENCES member (id) ON DELETE SET NULL,
    name         VARCHAR(255) NOT NULL,
    amount       INT         NOT NULL,
    status       VARCHAR(20) NOT NULL,
    reason       VARCHAR(50),
    confirmed_at TIMESTAMPTZ,
    UNIQUE (event_id, member_id)
);
CREATE INDEX idx_club_event_payment_member ON club_event_payment (member_id);
