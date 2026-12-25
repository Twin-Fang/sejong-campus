-- 되는 시간을 모아 약속 시간을 정하는 방. 날짜와 시각은 한국 시간이고, 시각은 0시부터 센 분이다(1440은 24:00)
CREATE TABLE meet (
    id                     UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    name                   VARCHAR(30) NOT NULL,
    creator_id             UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    dates                  DATE[]      NOT NULL,
    start_minute           INT         NOT NULL,
    end_minute             INT         NOT NULL,
    invite_code            VARCHAR(64) NOT NULL UNIQUE,
    -- 셋 다 비어 있으면 아직 정하기 전이다
    confirmed_date         DATE,
    confirmed_start_minute INT,
    confirmed_end_minute   INT,
    created_at             TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_meet_creator ON meet (creator_id);

-- slots는 되는 30분 칸의 시작 시각이다. responded가 거짓이면 아직 고르지 않은 것이고, 참인데 비어 있으면 되는 시간이 없는 것이다
CREATE TABLE meet_participant (
    meet_id   UUID        NOT NULL REFERENCES meet (id) ON DELETE CASCADE,
    member_id UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    slots     TIMESTAMP[] NOT NULL DEFAULT '{}',
    responded BOOLEAN     NOT NULL DEFAULT FALSE,
    joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    -- 나간 학생은 초대 링크로만 다시 들어온다
    left_at   TIMESTAMPTZ,
    PRIMARY KEY (meet_id, member_id)
);
CREATE INDEX idx_meet_participant_member ON meet_participant (member_id);
