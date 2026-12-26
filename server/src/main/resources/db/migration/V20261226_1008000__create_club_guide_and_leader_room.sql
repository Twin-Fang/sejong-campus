-- 동아리의 회장단
CREATE VIEW club_leader AS
SELECT club_id, member_id, grade FROM club_manager WHERE grade IN ('PRESIDENT', 'VICE_PRESIDENT');

-- 세종캠퍼스가 회장단에게 보내는 안내. club_ids가 비어 있으면 모든 동아리다. reminded_on은 읽지 않은 사람에게 마지막으로 다시 알린 날이다
CREATE TABLE club_guide (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title          VARCHAR(60)   NOT NULL,
    content        VARCHAR(2000) NOT NULL,
    president_only BOOLEAN       NOT NULL,
    club_ids       UUID[],
    sent_by        VARCHAR(255)  NOT NULL,
    reminded_on    DATE,
    created_at     TIMESTAMPTZ   NOT NULL DEFAULT now()
);
CREATE TABLE club_guide_read (
    guide_id  UUID NOT NULL REFERENCES club_guide (id) ON DELETE CASCADE,
    member_id UUID NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    PRIMARY KEY (guide_id, member_id)
);
CREATE INDEX idx_club_guide_read_member ON club_guide_read (member_id);

-- 세종캠퍼스와 회장단의 채팅방. 이름과 대화는 chat_room이 갖는다. admin_read_seq는 관리자가 어디까지 읽었는지다
CREATE TABLE club_leader_room (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    president_only BOOLEAN     NOT NULL,
    club_ids       UUID[],
    admin_read_seq BIGINT      NOT NULL DEFAULT 0,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 닫은 방에는 더 보낼 수 없고 지난 대화는 볼 수 있다
ALTER TABLE chat_room ADD COLUMN closed_at TIMESTAMPTZ;
-- 관리자가 세종캠퍼스 이름으로 보낸 메시지에만 있다. 누가 보냈는지는 관리자에게만 보인다
ALTER TABLE chat_message ADD COLUMN admin_name VARCHAR(255);
