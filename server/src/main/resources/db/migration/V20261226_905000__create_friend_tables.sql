-- 두 회원의 요청이나 친구 사이 한 줄. id는 두 회원 id로 만들어, 끊었다가 다시 친구가 돼도 같은 채팅방(chat_room.target_id)을 쓴다
CREATE TABLE friendship (
    id           UUID PRIMARY KEY,
    requester_id UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    addressee_id UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    status       VARCHAR(20) NOT NULL,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    accepted_at  TIMESTAMPTZ,
    CHECK (requester_id <> addressee_id)
);
CREATE UNIQUE INDEX uk_friendship_pair ON friendship (least(requester_id, addressee_id), greatest(requester_id, addressee_id));
CREATE INDEX idx_friendship_requester ON friendship (requester_id);
CREATE INDEX idx_friendship_addressee ON friendship (addressee_id);

-- QR에 담는 코드. 여러 친구가 한 QR을 찍을 수 있어 쓴 뒤에도 시간이 지날 때까지 남긴다
CREATE TABLE friend_code (
    code       VARCHAR(64) PRIMARY KEY,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    expires_at TIMESTAMPTZ NOT NULL
);
CREATE INDEX idx_friend_code_member ON friend_code (member_id);

-- 회원마다 오늘과 이번 1분에 친구를 찾은 횟수. 무엇을 찾았는지는 남기지 않는다
CREATE TABLE friend_search_count (
    member_id    UUID PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    day          DATE        NOT NULL,
    day_count    INT         NOT NULL,
    minute       TIMESTAMPTZ NOT NULL,
    minute_count INT         NOT NULL
);

-- 학번이나 이름으로 나를 찾을 수 있는지
ALTER TABLE member ADD COLUMN searchable BOOLEAN NOT NULL DEFAULT TRUE;
