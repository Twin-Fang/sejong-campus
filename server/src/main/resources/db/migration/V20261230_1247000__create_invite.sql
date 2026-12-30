-- 학생마다 하나인 초대 코드. 초대한 학생이 탈퇴해도 남겨서, 이미 받은 코드로 가입한 친구가 보상을 받게 한다
CREATE TABLE invite_code (
    code      VARCHAR(8) PRIMARY KEY,
    member_id UUID UNIQUE REFERENCES member (id) ON DELETE SET NULL
);

-- 초대받아 처음 가입한 기록. 금액은 그때 준 크레딧이고, taken은 관리자가 회수한 크레딧이다
CREATE TABLE invite (
    id             UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    inviter_id     UUID        REFERENCES member (id) ON DELETE SET NULL,
    invitee_id     UUID UNIQUE REFERENCES member (id) ON DELETE SET NULL,
    inviter_amount INTEGER     NOT NULL,
    invitee_amount INTEGER     NOT NULL,
    inviter_taken  INTEGER     NOT NULL DEFAULT 0,
    invitee_taken  INTEGER     NOT NULL DEFAULT 0,
    taken_at       TIMESTAMPTZ,
    taken_reason   VARCHAR(100),
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_invite_inviter ON invite (inviter_id);
CREATE INDEX idx_invite_created ON invite (created_at DESC);
