-- 집현캠퍼스를 연결한 회원. 끊거나 탈퇴하면 이 줄을 지우고, 그 회원의 나머지 줄도 함께 지워진다
CREATE TABLE ecampus_connection (
    member_id            UUID PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    connected_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    checked_at           TIMESTAMPTZ,
    refreshed_at         TIMESTAMPTZ,
    -- 학교가 저장한 비밀번호를 거절한 때. 그 뒤에 비밀번호를 새로 저장하면 다시 모은다
    password_required_at TIMESTAMPTZ
);

-- id는 집현캠퍼스의 과목 번호다. 비교과는 과목번호가 없고, 공동 분반은 sections에 쉼표로 이어 적는다
CREATE TABLE ecampus_course (
    id              BIGINT PRIMARY KEY,
    name            TEXT        NOT NULL,
    course_number   VARCHAR(6),
    sections        TEXT        NOT NULL DEFAULT '',
    extracurricular BOOLEAN     NOT NULL,
    year            INT         NOT NULL,
    term_code       VARCHAR(2)  NOT NULL,
    collected_at    TIMESTAMPTZ
);

-- ready_at은 이 회원이 연결한 뒤 과목을 처음 모은 때다. 그 뒤에 찾은 글만 새 글로 본다
CREATE TABLE ecampus_enrollment (
    member_id UUID   NOT NULL REFERENCES ecampus_connection (member_id) ON DELETE CASCADE,
    course_id BIGINT NOT NULL REFERENCES ecampus_course (id) ON DELETE CASCADE,
    ready_at  TIMESTAMPTZ,
    PRIMARY KEY (member_id, course_id)
);
CREATE INDEX idx_ecampus_enrollment_course ON ecampus_enrollment (course_id);

-- 본문, 첨부 파일, 작성자는 저장하지 않는다. board_id가 0이면 게시판이 아니라 과목 화면에 바로 올린 자료다
CREATE TABLE ecampus_post (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    course_id     BIGINT      NOT NULL REFERENCES ecampus_course (id) ON DELETE CASCADE,
    kind          VARCHAR(20) NOT NULL,
    board_id      BIGINT      NOT NULL,
    source_id     BIGINT      NOT NULL,
    module        VARCHAR(20) NOT NULL,
    title         TEXT        NOT NULL,
    posted_on     DATE,
    first_seen_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    notified      BOOLEAN     NOT NULL,
    UNIQUE (course_id, board_id, source_id)
);
CREATE INDEX idx_ecampus_post_waiting ON ecampus_post (course_id) WHERE NOT notified;

CREATE TABLE ecampus_post_read (
    member_id UUID NOT NULL REFERENCES ecampus_connection (member_id) ON DELETE CASCADE,
    post_id   UUID NOT NULL REFERENCES ecampus_post (id) ON DELETE CASCADE,
    PRIMARY KEY (member_id, post_id)
);
CREATE INDEX idx_ecampus_post_read_post ON ecampus_post_read (post_id);

-- 과제와 영상
CREATE TABLE ecampus_task (
    id        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    course_id BIGINT      NOT NULL REFERENCES ecampus_course (id) ON DELETE CASCADE,
    module_id BIGINT      NOT NULL UNIQUE,
    kind      VARCHAR(20) NOT NULL,
    title     TEXT        NOT NULL,
    starts_at TIMESTAMPTZ,
    ends_at   TIMESTAMPTZ
);
CREATE INDEX idx_ecampus_task_course ON ecampus_task (course_id);

-- 회원마다 냈는지, 다 봤는지. 집현캠퍼스가 알려 주지 않은 것은 줄이 없다
CREATE TABLE ecampus_task_state (
    member_id UUID    NOT NULL REFERENCES ecampus_connection (member_id) ON DELETE CASCADE,
    task_id   UUID    NOT NULL REFERENCES ecampus_task (id) ON DELETE CASCADE,
    done      BOOLEAN NOT NULL,
    PRIMARY KEY (member_id, task_id)
);
CREATE INDEX idx_ecampus_task_state_task ON ecampus_task_state (task_id);
