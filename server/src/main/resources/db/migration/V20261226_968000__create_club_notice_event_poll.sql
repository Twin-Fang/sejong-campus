-- 동아리의 부원과 운영진. 둘 다인 학생도 한 줄이다
CREATE VIEW club_person AS
SELECT club_id, member_id FROM club_member UNION SELECT club_id, member_id FROM club_manager;

-- 부원과 운영진만 보는 공지. 쓴 운영진이 탈퇴해도 남긴다. reminded_on은 읽지 않은 사람에게 마지막으로 다시 알린 날이다
CREATE TABLE club_notice (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    club_id     UUID          NOT NULL REFERENCES club (id) ON DELETE CASCADE,
    author_id   UUID          REFERENCES member (id) ON DELETE SET NULL,
    title       VARCHAR(60)   NOT NULL,
    content     VARCHAR(2000) NOT NULL,
    reminded_on DATE,
    created_at  TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ
);
CREATE INDEX idx_club_notice_club ON club_notice (club_id, created_at DESC);
CREATE INDEX idx_club_notice_author ON club_notice (author_id);

CREATE TABLE club_notice_read (
    notice_id UUID NOT NULL REFERENCES club_notice (id) ON DELETE CASCADE,
    member_id UUID NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    PRIMARY KEY (notice_id, member_id)
);
CREATE INDEX idx_club_notice_read_member ON club_notice_read (member_id);

-- answer_until이 비어 있으면 시작할 때까지 답을 받는다. 취소한 행사는 canceled_at을 적고 남긴다
CREATE TABLE club_event (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name         VARCHAR(60)  NOT NULL,
    place        VARCHAR(100),
    starts_at    TIMESTAMPTZ  NOT NULL,
    ends_at      TIMESTAMPTZ,
    description  VARCHAR(1000),
    answerable   BOOLEAN      NOT NULL,
    answer_until TIMESTAMPTZ,
    canceled_at  TIMESTAMPTZ,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CHECK (ends_at > starts_at),
    CHECK (answer_until <= starts_at)
);
CREATE INDEX idx_club_event_starts_at ON club_event (starts_at);

-- 행사를 여는 동아리(HOST)와 초대한 동아리(PENDING, ACCEPTED, DECLINED). reminded_on은 그 동아리에서 답하지 않은 사람에게 다시 알린 날이다
CREATE TABLE club_event_club (
    event_id    UUID        NOT NULL REFERENCES club_event (id) ON DELETE CASCADE,
    club_id     UUID        NOT NULL REFERENCES club (id) ON DELETE CASCADE,
    status      VARCHAR(20) NOT NULL,
    reminded_on DATE,
    PRIMARY KEY (event_id, club_id)
);
CREATE INDEX idx_club_event_club_club ON club_event_club (club_id);
CREATE UNIQUE INDEX uq_club_event_club_host ON club_event_club (event_id) WHERE status = 'HOST';

-- 두 동아리에 속한 학생도 답은 하나다
CREATE TABLE club_event_answer (
    event_id  UUID    NOT NULL REFERENCES club_event (id) ON DELETE CASCADE,
    member_id UUID    NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    attending BOOLEAN NOT NULL,
    PRIMARY KEY (event_id, member_id)
);
CREATE INDEX idx_club_event_answer_member ON club_event_answer (member_id);

CREATE TABLE club_poll (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    club_id     UUID         NOT NULL REFERENCES club (id) ON DELETE CASCADE,
    question    VARCHAR(100) NOT NULL,
    multiple    BOOLEAN      NOT NULL,
    anonymous   BOOLEAN      NOT NULL,
    closes_at   TIMESTAMPTZ,
    reminded_on DATE,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX idx_club_poll_club ON club_poll (club_id, created_at DESC);

CREATE TABLE club_poll_option (
    id       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    poll_id  UUID        NOT NULL REFERENCES club_poll (id) ON DELETE CASCADE,
    content  VARCHAR(50) NOT NULL,
    position INT         NOT NULL,
    UNIQUE (poll_id, position)
);

-- 익명 투표도 마감 전까지 바꿀 수 있게 누가 골랐는지 두지만, 조회에서는 고른 사람과 고른 보기를 함께 꺼내지 않는다
CREATE TABLE club_poll_vote (
    option_id UUID NOT NULL REFERENCES club_poll_option (id) ON DELETE CASCADE,
    member_id UUID NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    PRIMARY KEY (option_id, member_id)
);
CREATE INDEX idx_club_poll_vote_member ON club_poll_vote (member_id);
