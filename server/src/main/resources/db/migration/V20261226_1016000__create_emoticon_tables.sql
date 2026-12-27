-- 채팅 이모티콘의 묶음. 만든 회원이 탈퇴해도 이미 받은 학생이 쓸 수 있게 묶음은 남긴다. 관리자가 만든 묶음은 member_id가 비어 있다
CREATE TABLE emoticon_pack (
    id            UUID PRIMARY KEY,
    member_id     UUID         REFERENCES member (id) ON DELETE SET NULL,
    name          VARCHAR(20)  NOT NULL,
    summary       VARCHAR(100) NOT NULL,
    maker         VARCHAR(30)  NOT NULL,
    status        VARCHAR(20)  NOT NULL,
    -- 받지 않아도 모두가 쓰는 묶음
    default_pack  BOOLEAN      NOT NULL DEFAULT FALSE,
    reject_reason VARCHAR(200),
    -- 직접 만든 그림이고, 내려도 받은 학생이 계속 쓴다는 것에 동의하고 낸 때
    agreed_at     TIMESTAMPTZ,
    -- 처음 공개한 때. 비어 있으면 아직 아무도 받지 못한 신청이다
    published_at  TIMESTAMPTZ,
    handled_at    TIMESTAMPTZ,
    handled_by    VARCHAR(255),
    version       BIGINT       NOT NULL DEFAULT 0,
    created_at    TIMESTAMPTZ  NOT NULL,
    updated_at    TIMESTAMPTZ  NOT NULL
);
CREATE INDEX idx_emoticon_pack_status ON emoticon_pack (status, published_at DESC);
CREATE INDEX idx_emoticon_pack_member ON emoticon_pack (member_id);

-- 그림은 stored_file(purpose EMOTICON_IMAGE)에 있다. sort_order가 0인 것이 대표 그림이다. 묶음에서 뺀 그림도 이미 보낸 메시지에 보이게 남긴다
CREATE TABLE emoticon (
    id         UUID PRIMARY KEY,
    pack_id    UUID        NOT NULL REFERENCES emoticon_pack (id) ON DELETE CASCADE,
    name       VARCHAR(10) NOT NULL,
    sort_order INTEGER     NOT NULL,
    removed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL
);
CREATE INDEX idx_emoticon_pack_id ON emoticon (pack_id, sort_order);

-- 학생이 받은 묶음
CREATE TABLE member_emoticon_pack (
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    pack_id    UUID        NOT NULL REFERENCES emoticon_pack (id) ON DELETE CASCADE,
    sort_order INTEGER     NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (member_id, pack_id)
);
CREATE INDEX idx_member_emoticon_pack_pack ON member_emoticon_pack (pack_id);

-- 이모티콘 메시지는 content에 "이모티콘"을 넣는다. 다른 메시지와 이전 서버가 저장한 메시지는 비어 있다
ALTER TABLE chat_message ADD COLUMN emoticon_id UUID REFERENCES emoticon (id);
CREATE INDEX idx_chat_message_emoticon ON chat_message (emoticon_id) WHERE emoticon_id IS NOT NULL;
