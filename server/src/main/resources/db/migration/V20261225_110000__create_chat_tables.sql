-- 여러 서비스가 함께 쓰는 채팅방. kind와 target_id가 어느 서비스의 무엇에 딸린 방인지 가리킨다
CREATE TABLE chat_room (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    kind            VARCHAR(20)  NOT NULL,
    target_id       UUID         NOT NULL,
    -- 1:1 방에서 두 사람을 가리키는 값. 단체 방은 비어 있어 대상마다 하나만 생긴다
    direct_key      VARCHAR(32)  NOT NULL DEFAULT '',
    title           VARCHAR(100) NOT NULL,
    last_seq        BIGINT       NOT NULL DEFAULT 0,
    last_message_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT now(),
    UNIQUE (kind, target_id, direct_key)
);

-- 나간 사람의 줄은 남겨 두고 left_at을 적는다. 탈퇴하면 줄이 지워지고 보낸 메시지는 보낸 사람만 비워진다
CREATE TABLE chat_participant (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_id        UUID        NOT NULL REFERENCES chat_room (id) ON DELETE CASCADE,
    member_id      UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    author_display VARCHAR(20) NOT NULL,
    -- 들어오기 전의 마지막 번호. 이 번호까지는 보여 주지 않는다
    joined_seq     BIGINT      NOT NULL DEFAULT 0,
    last_read_seq  BIGINT      NOT NULL DEFAULT 0,
    muted          BOOLEAN     NOT NULL DEFAULT FALSE,
    left_at        TIMESTAMPTZ,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (room_id, member_id)
);
CREATE INDEX idx_chat_participant_member ON chat_participant (member_id) WHERE left_at IS NULL;

CREATE TABLE chat_message (
    id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_id           UUID        NOT NULL REFERENCES chat_room (id) ON DELETE CASCADE,
    seq               BIGINT      NOT NULL,
    sender_id         UUID        REFERENCES chat_participant (id) ON DELETE SET NULL,
    type              VARCHAR(20) NOT NULL,
    content           TEXT        NOT NULL,
    -- 보낸 쪽이 정한 값. 같은 메시지를 다시 보내도 한 번만 저장한다
    client_message_id UUID,
    created_at        TIMESTAMPTZ NOT NULL,
    UNIQUE (room_id, seq),
    UNIQUE (sender_id, client_message_id)
);

-- 신고한 학생이 탈퇴해도 신고는 남긴다
CREATE TABLE chat_report (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    message_id UUID         NOT NULL REFERENCES chat_message (id) ON DELETE CASCADE,
    member_id  UUID         REFERENCES member (id) ON DELETE SET NULL,
    reason     VARCHAR(20)  NOT NULL,
    detail     VARCHAR(200) NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    UNIQUE (message_id, member_id)
);
