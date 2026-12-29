-- 세종캠퍼스와 학생 한 명의 채팅방. 대화는 chat_room이 갖는다. admin_read_seq는 관리자가 어디까지 읽었는지다
CREATE TABLE support_room (
    member_id      UUID PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    admin_read_seq BIGINT      NOT NULL DEFAULT 0,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
