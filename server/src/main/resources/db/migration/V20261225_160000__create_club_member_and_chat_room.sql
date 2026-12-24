-- 동아리 부원. 운영진은 club_manager에 따로 둔다
CREATE TABLE club_member (
    id         UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    club_id    UUID        NOT NULL REFERENCES club (id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (club_id, member_id)
);
CREATE INDEX idx_club_member_member ON club_member (member_id);

-- 동아리 채팅방. 대화와 참여자는 chat_room이 이 id를 target_id로 가리킨다. 없앤 방은 관리자가 어느 동아리의 대화인지 알 수 있게 남긴다
CREATE TABLE club_chat_room (
    id         UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    club_id    UUID        NOT NULL REFERENCES club (id) ON DELETE CASCADE,
    name       VARCHAR(30) NOT NULL,
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_club_chat_room_club ON club_chat_room (club_id);
