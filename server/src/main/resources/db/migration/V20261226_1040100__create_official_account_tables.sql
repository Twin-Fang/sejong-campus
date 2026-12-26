-- 공식 계정. 동아리는 club과 club_manager를, 그 밖의 단체는 entry_group과 entry_group_manager를 그대로 읽는다.
-- 배포하는 동안 이전 서버는 kind, introduction, leader 없이 넣는다
ALTER TABLE entry_group ADD COLUMN kind VARCHAR(20) NOT NULL DEFAULT 'OTHER';
ALTER TABLE entry_group ADD COLUMN introduction VARCHAR(150) NOT NULL DEFAULT '';
ALTER TABLE entry_group_manager ADD COLUMN leader BOOLEAN NOT NULL DEFAULT FALSE;
CREATE UNIQUE INDEX uq_entry_group_manager_leader ON entry_group_manager (group_id) WHERE leader;

-- 관리자가 멈추거나 지운 계정만 있다. account_id는 club이나 entry_group의 id다.
-- purged_at은 글과 스토리와 댓글을 완전히 지운 때다
CREATE TABLE official_account_status (
    account_id  UUID PRIMARY KEY,
    stopped_at  TIMESTAMPTZ,
    stop_reason VARCHAR(200),
    deleted_at  TIMESTAMPTZ,
    purged_at   TIMESTAMPTZ
);

-- 동아리가 있으면 공식 계정도 있다
CREATE VIEW official_account AS
SELECT t.*, s.stopped_at, s.stop_reason, s.deleted_at, s.purged_at, s.stopped_at IS NULL AND s.deleted_at IS NULL AS open
FROM (
    SELECT id, 'CLUB' AS type, 'CLUB' AS kind, name, coalesce(summary, '') AS introduction FROM club
    UNION ALL
    SELECT id, 'GROUP', kind, name, introduction FROM entry_group
) t LEFT JOIN official_account_status s ON s.account_id = t.id;

-- 단체의 이름으로 올릴 수 있는 학생
CREATE VIEW official_operator AS
SELECT club_id AS account_id, member_id, grade AS role FROM club_manager
UNION ALL
SELECT group_id, member_id, CASE WHEN leader THEN 'LEADER' ELSE 'OPERATOR' END FROM entry_group_manager;

CREATE TABLE official_follow (
    account_id UUID        NOT NULL,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    notified   BOOLEAN     NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (account_id, member_id)
);
CREATE INDEX idx_official_follow_member ON official_follow (member_id);

CREATE TABLE official_block (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id UUID        NOT NULL,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (member_id, account_id)
);

-- 계정 자체의 신고. 글과 스토리와 댓글의 신고는 feed_report에 있다. 신고한 학생이 탈퇴해도 남긴다
CREATE TABLE official_report (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id UUID         NOT NULL,
    member_id  UUID         REFERENCES member (id) ON DELETE SET NULL,
    reason     VARCHAR(20)  NOT NULL,
    detail     VARCHAR(200) NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    handled_at TIMESTAMPTZ,
    handled_by VARCHAR(255)
);
CREATE UNIQUE INDEX uq_official_report_open ON official_report (account_id, member_id) WHERE handled_at IS NULL;
CREATE INDEX idx_official_report_member ON official_report (member_id);

-- 단체의 이름으로 올리면 member_id를 비우고 실제로 올린 학생을 posted_by에 적는다.
-- 이전 서버는 member_id로 회원을 찾으므로 단체의 글을 올린 학생의 이름으로 보여 주지 않고 뺀다.
-- posted_by는 같은 단체의 운영자와 관리자에게만 보인다
ALTER TABLE feed_post ALTER COLUMN member_id DROP NOT NULL;
ALTER TABLE feed_post ADD COLUMN account_id UUID;
ALTER TABLE feed_post ADD COLUMN posted_by UUID REFERENCES member (id) ON DELETE SET NULL;
ALTER TABLE feed_post ADD COLUMN deleted_by UUID REFERENCES member (id) ON DELETE SET NULL;
ALTER TABLE feed_post ADD COLUMN hidden_reason VARCHAR(200);
ALTER TABLE feed_post ADD CHECK (num_nonnulls(member_id, account_id) = 1);
CREATE INDEX idx_feed_post_account ON feed_post (account_id, created_at DESC) WHERE account_id IS NOT NULL;
CREATE INDEX idx_feed_post_posted_by ON feed_post (posted_by) WHERE posted_by IS NOT NULL;
CREATE INDEX idx_feed_post_deleted_by ON feed_post (deleted_by) WHERE deleted_by IS NOT NULL;

ALTER TABLE story ALTER COLUMN member_id DROP NOT NULL;
ALTER TABLE story ADD COLUMN account_id UUID;
ALTER TABLE story ADD COLUMN posted_by UUID REFERENCES member (id) ON DELETE SET NULL;
ALTER TABLE story ADD COLUMN deleted_by UUID REFERENCES member (id) ON DELETE SET NULL;
ALTER TABLE story ADD COLUMN hidden_reason VARCHAR(200);
ALTER TABLE story ADD CHECK (num_nonnulls(member_id, account_id) = 1);
CREATE INDEX idx_story_account ON story (account_id) WHERE account_id IS NOT NULL;
CREATE INDEX idx_story_posted_by ON story (posted_by) WHERE posted_by IS NOT NULL;
CREATE INDEX idx_story_deleted_by ON story (deleted_by) WHERE deleted_by IS NOT NULL;

-- 탈퇴한 학생이나 완전히 지운 단체의 댓글은 member_id와 account_id가 모두 비어 있다
ALTER TABLE feed_comment ADD COLUMN account_id UUID;
ALTER TABLE feed_comment ADD COLUMN posted_by UUID REFERENCES member (id) ON DELETE SET NULL;
ALTER TABLE feed_comment ADD COLUMN deleted_by UUID REFERENCES member (id) ON DELETE SET NULL;
ALTER TABLE feed_comment ADD COLUMN hidden_reason VARCHAR(200);
ALTER TABLE feed_comment ADD CHECK (member_id IS NULL OR account_id IS NULL);
CREATE INDEX idx_feed_comment_account ON feed_comment (account_id, created_at DESC) WHERE account_id IS NOT NULL;
CREATE INDEX idx_feed_comment_posted_by ON feed_comment (posted_by) WHERE posted_by IS NOT NULL;
CREATE INDEX idx_feed_comment_deleted_by ON feed_comment (deleted_by) WHERE deleted_by IS NOT NULL;
