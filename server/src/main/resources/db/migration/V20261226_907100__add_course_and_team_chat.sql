-- 학기, 과목, 분반마다 하나인 채팅방. 대화와 참여자는 chat_room이 이 id를 target_id로 가리킨다
CREATE TABLE course_chat_room (
    id            UUID PRIMARY KEY      DEFAULT gen_random_uuid(),
    year          INT          NOT NULL,
    term_code     VARCHAR(10)  NOT NULL,
    course_number VARCHAR(20)  NOT NULL,
    section       VARCHAR(10)  NOT NULL,
    name          VARCHAR(100) NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    UNIQUE (year, term_code, course_number, section)
);

-- 학생이 만든 팀 채팅방. 초대 코드를 바꾸면 전에 보낸 링크로는 들어올 수 없다
CREATE TABLE team_chat_room (
    id              UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    name            VARCHAR(30) NOT NULL,
    creator_id      UUID        REFERENCES member (id) ON DELETE SET NULL,
    invite_code     VARCHAR(64) NOT NULL UNIQUE,
    code_changed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_team_chat_room_creator ON team_chat_room (creator_id);

-- 방마다 하나인 고정한 공지
ALTER TABLE chat_room ADD COLUMN pinned_message_id UUID REFERENCES chat_message (id) ON DELETE SET NULL;
ALTER TABLE chat_room ADD COLUMN pinned_by UUID REFERENCES chat_participant (id) ON DELETE SET NULL;
ALTER TABLE chat_room ADD COLUMN pinned_at TIMESTAMPTZ;
CREATE INDEX idx_chat_room_pinned_message ON chat_room (pinned_message_id) WHERE pinned_message_id IS NOT NULL;
CREATE INDEX idx_chat_room_pinned_by ON chat_room (pinned_by) WHERE pinned_by IS NOT NULL;
