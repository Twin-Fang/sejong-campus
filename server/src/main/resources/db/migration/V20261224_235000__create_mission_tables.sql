-- 연속 출석: 일일 보상을 받는 날이 이어진 만큼 센다
ALTER TABLE daily_credit_grant ADD COLUMN streak_days INTEGER NOT NULL DEFAULT 1;

CREATE TABLE mission_event (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title       VARCHAR(40)  NOT NULL,
    description VARCHAR(100) NOT NULL,
    method      VARCHAR(10)  NOT NULL CHECK (method IN ('LINK', 'CODE')),
    url         VARCHAR(500),
    code        VARCHAR(20),
    starts_at   TIMESTAMPTZ  NOT NULL,
    ends_at     TIMESTAMPTZ  NOT NULL,
    reward      INTEGER      NOT NULL CHECK (reward > 0),
    claim_limit INTEGER      NOT NULL CHECK (claim_limit > 0),
    enabled     BOOLEAN      NOT NULL DEFAULT true,
    created_by  VARCHAR(255) NOT NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- 링크를 열었거나 코드를 맞힌 때와, 코드를 넣어 본 횟수
CREATE TABLE mission_event_progress (
    event_id     UUID        NOT NULL REFERENCES mission_event (id) ON DELETE CASCADE,
    member_id    UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    done_at      TIMESTAMPTZ,
    tried_count  INTEGER     NOT NULL DEFAULT 0,
    tried_at     TIMESTAMPTZ,
    PRIMARY KEY (event_id, member_id)
);

-- 같은 미션은 한 번만 준다. 탈퇴하고 다시 가입해도 이어지게 학번을 알아볼 수 없게 바꾼 값으로 남긴다
CREATE TABLE mission_claim (
    student_hash VARCHAR(64)  NOT NULL,
    claim_key    VARCHAR(100) NOT NULL,
    amount       INTEGER      NOT NULL,
    event_id     UUID REFERENCES mission_event (id),
    claimed_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    PRIMARY KEY (student_hash, claim_key)
);

CREATE INDEX idx_mission_claim_event ON mission_claim (event_id);
