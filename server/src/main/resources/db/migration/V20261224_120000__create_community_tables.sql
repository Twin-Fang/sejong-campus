-- 비어 있으면 아직 커뮤니티 이용에 동의하지 않은 회원이다
ALTER TABLE member ADD COLUMN community_consented_at TIMESTAMPTZ;

CREATE TABLE community_board (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name        VARCHAR(20)  NOT NULL UNIQUE,
    description VARCHAR(100) NOT NULL DEFAULT '',
    sort_order  INTEGER      NOT NULL
);

INSERT INTO community_board (name, description, sort_order) VALUES
    ('자유', '무엇이든 편하게 이야기해요', 1),
    ('질문', '학교생활에서 궁금한 것을 물어봐요', 2),
    ('신입생', '새내기끼리 묻고 알려 줘요', 3);

CREATE TABLE community_post (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    board_id       UUID         NOT NULL REFERENCES community_board (id),
    member_id      UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    title          VARCHAR(100) NOT NULL,
    content        TEXT         NOT NULL,
    author_display VARCHAR(20)  NOT NULL,
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX idx_community_post_board ON community_post (board_id, created_at DESC);
CREATE INDEX idx_community_post_created ON community_post (created_at DESC);
CREATE INDEX idx_community_post_member ON community_post (member_id);

-- 다른 학생의 답글을 남기려고 댓글은 지워도 줄은 두고 내용만 비운다
CREATE TABLE community_comment (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id        UUID        NOT NULL REFERENCES community_post (id) ON DELETE CASCADE,
    member_id      UUID        REFERENCES member (id) ON DELETE SET NULL,
    parent_id      UUID        REFERENCES community_comment (id) ON DELETE CASCADE,
    content        TEXT        NOT NULL,
    author_display VARCHAR(20) NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at     TIMESTAMPTZ
);
CREATE INDEX idx_community_comment_post ON community_comment (post_id, created_at);
CREATE INDEX idx_community_comment_member ON community_comment (member_id);
CREATE INDEX idx_community_comment_parent ON community_comment (parent_id);

-- 한 글 안에서 쓰는 익명 번호. 탈퇴한 학생의 번호를 다른 학생이 이어받지 않게 줄은 남긴다
CREATE TABLE community_anonymous (
    post_id   UUID    NOT NULL REFERENCES community_post (id) ON DELETE CASCADE,
    number    INTEGER NOT NULL,
    member_id UUID    REFERENCES member (id) ON DELETE SET NULL,
    PRIMARY KEY (post_id, number),
    UNIQUE (post_id, member_id)
);

CREATE TABLE community_post_like (
    post_id    UUID        NOT NULL REFERENCES community_post (id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (post_id, member_id)
);

CREATE TABLE community_comment_like (
    comment_id UUID        NOT NULL REFERENCES community_comment (id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (comment_id, member_id)
);

CREATE TABLE community_notification (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    comment_id UUID        NOT NULL REFERENCES community_comment (id) ON DELETE CASCADE,
    type       VARCHAR(20) NOT NULL,
    read_at    TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_community_notification_member ON community_notification (member_id, created_at DESC);
