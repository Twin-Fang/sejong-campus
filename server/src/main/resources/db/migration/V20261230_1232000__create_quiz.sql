-- 학생이 만든 퀴즈. questions는 문제와 정답의 목록이고, 사진은 stored_file(purpose QUIZ_IMAGE, target_id는 만든 회원)에 있다.
-- hidden_reason이 있으면 관리자가 숨긴 퀴즈다
CREATE TABLE quiz (
    id             UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    owner_id       UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    title          VARCHAR(40) NOT NULL,
    questions      JSONB       NOT NULL,
    completed      BOOLEAN     NOT NULL DEFAULT FALSE,
    hidden_reason  VARCHAR(100),
    last_opened_at TIMESTAMPTZ,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_quiz_owner ON quiz (owner_id, updated_at DESC);

-- 함께 푸는 방. 연 때의 제목과 문제를 복사해 둬서 퀴즈를 고치거나 지워도 바뀌지 않는다.
-- 방장이 host_seen_at에서 3분 동안 돌아오지 않으면 끝난 것으로 본다. 단계는 저장하지 않고 시각으로 셈한다.
-- 결과는 기한 없이 남기므로 닫힌 지 오래된 방의 code는 비워서 다른 방이 쓰게 한다.
-- close_reason은 관리자가 닫았을 때만 있고, 있으면 지난 결과도 보이지 않는다
CREATE TABLE quiz_room (
    id               UUID PRIMARY KEY      DEFAULT gen_random_uuid(),
    code             VARCHAR(4)   UNIQUE,
    name             VARCHAR(30)  NOT NULL,
    quiz_id          UUID         REFERENCES quiz (id) ON DELETE SET NULL,
    quiz_title       VARCHAR(40)  NOT NULL,
    questions        JSONB        NOT NULL,
    host_id          UUID         REFERENCES member (id) ON DELETE SET NULL,
    nickname_allowed BOOLEAN      NOT NULL,
    host_plays       BOOLEAN      NOT NULL,
    current_round    INT          NOT NULL DEFAULT 1,
    version          BIGINT       NOT NULL DEFAULT 1,
    host_seen_at     TIMESTAMPTZ  NOT NULL DEFAULT clock_timestamp(),
    host_left        BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    closed_at        TIMESTAMPTZ,
    close_reason     VARCHAR(100)
);
CREATE INDEX idx_quiz_room_quiz ON quiz_room (quiz_id);
CREATE INDEX idx_quiz_room_host ON quiz_room (host_id);

-- 한 번 푸는 것. "한 번 더 풀기"를 하면 같은 방에 다음 차례가 생긴다. number는 지금 문제이고 0이면 대기실이다
CREATE TABLE quiz_round (
    room_id       UUID NOT NULL REFERENCES quiz_room (id) ON DELETE CASCADE,
    round         INT  NOT NULL,
    number        INT  NOT NULL DEFAULT 0,
    starts_at     TIMESTAMPTZ,
    ends_at       TIMESTAMPTZ,
    finished_at   TIMESTAMPTZ,
    finish_reason VARCHAR(10),
    PRIMARY KEY (room_id, round)
);

-- 방에서는 name만 보인다. 실명 방이면 학교 계정의 이름이다. 시작한 뒤에 나가면 left_at을 적고 답은 남긴다
CREATE TABLE quiz_player (
    id        UUID PRIMARY KEY      DEFAULT gen_random_uuid(),
    room_id   UUID         NOT NULL,
    round     INT          NOT NULL,
    member_id UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    name      VARCHAR(255) NOT NULL,
    joined_at TIMESTAMPTZ  NOT NULL DEFAULT clock_timestamp(),
    left_at   TIMESTAMPTZ,
    FOREIGN KEY (room_id, round) REFERENCES quiz_round (room_id, round) ON DELETE CASCADE,
    UNIQUE (room_id, round, member_id)
);
CREATE INDEX idx_quiz_player_member ON quiz_player (member_id);

CREATE TABLE quiz_answer (
    player_id      UUID        NOT NULL REFERENCES quiz_player (id) ON DELETE CASCADE,
    number         INT         NOT NULL,
    answer         VARCHAR(30) NOT NULL,
    correct        BOOLEAN     NOT NULL,
    elapsed_millis BIGINT      NOT NULL,
    PRIMARY KEY (player_id, number)
);

-- 방(이름)이나 퀴즈(문제)에 한 신고. 둘 가운데 하나만 적는다
CREATE TABLE quiz_report (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_id    UUID         REFERENCES quiz_room (id) ON DELETE CASCADE,
    quiz_id    UUID         REFERENCES quiz (id) ON DELETE CASCADE,
    member_id  UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    reason     VARCHAR(30)  NOT NULL,
    detail     VARCHAR(200) NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    handled_at TIMESTAMPTZ,
    handled_by VARCHAR(255),
    CHECK (num_nonnulls(room_id, quiz_id) = 1),
    UNIQUE (room_id, member_id),
    UNIQUE (quiz_id, member_id)
);
CREATE INDEX idx_quiz_report_member ON quiz_report (member_id);

-- 채팅방에 보낸 퀴즈 방이나 결과. 이 칸을 모르는 화면은 content의 글과 주소를 보인다
ALTER TABLE chat_message ADD COLUMN quiz JSONB;
