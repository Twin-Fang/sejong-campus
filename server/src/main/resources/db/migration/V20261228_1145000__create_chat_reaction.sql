-- 메시지에 한 공감. 한 사람이 한 메시지에 하나만 한다. 방에서 나가도 남고, 탈퇴하면 참여자 줄과 함께 지워진다
CREATE TABLE chat_reaction (
    message_id     UUID        NOT NULL REFERENCES chat_message (id) ON DELETE CASCADE,
    participant_id UUID        NOT NULL REFERENCES chat_participant (id) ON DELETE CASCADE,
    type           VARCHAR(20) NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (message_id, participant_id)
);
CREATE INDEX idx_chat_reaction_participant ON chat_reaction (participant_id);

-- 실시간으로 알릴 때 붙이는 번호. 받는 순서가 바뀌어도 화면이 마지막 것을 고른다
CREATE SEQUENCE chat_reaction_version;
