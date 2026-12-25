-- 학생회처럼 동아리가 아닌 곳. 관리자가 등록하고 맡을 사람을 정한다
CREATE TABLE entry_group (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name       VARCHAR(50) NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE entry_group_manager (
    group_id  UUID NOT NULL REFERENCES entry_group (id) ON DELETE CASCADE,
    member_id UUID NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    PRIMARY KEY (group_id, member_id)
);
CREATE INDEX idx_entry_group_manager_member ON entry_group_manager (member_id);

-- 신청을 받아 받을 사람을 정하는 행사. 동아리나 단체 한 곳이 올린다. 동아리 안에서 참석만 묻는 club_event와 다르다.
-- late_minutes는 받기 시작한 뒤 이만큼 지나면 다음 순번에게 넘길 수 있다는 뜻이고, 비어 있으면 늦어도 넘기지 않는다.
-- departments가 비어 있으면 모든 학과가 신청한다. applicant_count는 마감한 뒤 정하는 방식에서 정할 때 있던 사람 수다
CREATE TABLE entry_event (
    id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    club_id           UUID          REFERENCES club (id) ON DELETE CASCADE,
    group_id          UUID          REFERENCES entry_group (id) ON DELETE CASCADE,
    name              VARCHAR(60)   NOT NULL,
    description       VARCHAR(1000),
    place             VARCHAR(100)  NOT NULL,
    receive_starts_at TIMESTAMPTZ   NOT NULL,
    receive_ends_at   TIMESTAMPTZ   NOT NULL,
    capacity          INT           NOT NULL CHECK (capacity > 0),
    method            VARCHAR(30)   NOT NULL,
    opens_at          TIMESTAMPTZ   NOT NULL,
    closes_at         TIMESTAMPTZ   NOT NULL,
    late_minutes      INT           CHECK (late_minutes > 0),
    leave_allowed     BOOLEAN       NOT NULL,
    departments       VARCHAR(100)[] NOT NULL DEFAULT '{}',
    applicant_count   INT,
    decided_at        TIMESTAMPTZ,
    alarmed_at        TIMESTAMPTZ,
    canceled_at       TIMESTAMPTZ,
    created_at        TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CHECK (num_nonnulls(club_id, group_id) = 1),
    CHECK (receive_ends_at > receive_starts_at),
    CHECK (closes_at > opens_at),
    CHECK (closes_at <= receive_ends_at)
);
CREATE INDEX idx_entry_event_club ON entry_event (club_id);
CREATE INDEX idx_entry_event_group ON entry_event (group_id);
CREATE INDEX idx_entry_event_receive_ends_at ON entry_event (receive_ends_at);

-- number는 신청한 순서, rank는 정한 순서다. 선착순은 둘이 같고 추첨은 정할 때 rank를 적는다.
-- 탈퇴하거나 행사가 끝난 지 30일이 지나면 member_id만 지워서 몇 명이 받았는지는 남긴다
CREATE TABLE entry (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id    UUID        NOT NULL REFERENCES entry_event (id) ON DELETE CASCADE,
    member_id   UUID        REFERENCES member (id) ON DELETE SET NULL,
    number      INT         NOT NULL,
    rank        INT,
    status      VARCHAR(20) NOT NULL,
    applied_at  TIMESTAMPTZ NOT NULL,
    promoted_at TIMESTAMPTZ,
    received_at TIMESTAMPTZ,
    UNIQUE (event_id, member_id),
    UNIQUE (event_id, number),
    UNIQUE (event_id, rank)
);
CREATE INDEX idx_entry_member ON entry (member_id);

-- 신청이 열리기 전에 알려 달라고 한 학생
CREATE TABLE entry_event_alarm (
    event_id  UUID NOT NULL REFERENCES entry_event (id) ON DELETE CASCADE,
    member_id UUID NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    PRIMARY KEY (event_id, member_id)
);
CREATE INDEX idx_entry_event_alarm_member ON entry_event_alarm (member_id);
