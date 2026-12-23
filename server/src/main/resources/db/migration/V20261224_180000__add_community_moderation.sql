ALTER TABLE community_board ADD COLUMN hidden BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE community_post ADD COLUMN hidden BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE community_comment ADD COLUMN hidden BOOLEAN NOT NULL DEFAULT FALSE;

-- 글과 댓글 중 하나만 가리킨다. 신고한 학생이 탈퇴해도 신고는 남긴다
CREATE TABLE community_report (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id    UUID REFERENCES community_post (id) ON DELETE CASCADE,
    comment_id UUID REFERENCES community_comment (id) ON DELETE CASCADE,
    member_id  UUID REFERENCES member (id) ON DELETE SET NULL,
    reason     VARCHAR(20)  NOT NULL,
    detail     VARCHAR(200) NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    handled_at TIMESTAMPTZ,
    handled_by VARCHAR(255),
    CHECK ((post_id IS NULL) <> (comment_id IS NULL)),
    UNIQUE (post_id, member_id),
    UNIQUE (comment_id, member_id)
);

-- 차단당한 학생이 탈퇴해도 줄은 남긴다. 실명 글과 익명 차단이 함께 사라지면 둘이 같은 사람인 것이 드러난다
CREATE TABLE community_block (
    id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    member_id         UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    blocked_member_id UUID        REFERENCES member (id) ON DELETE SET NULL,
    author_display    VARCHAR(20) NOT NULL,
    anonymous         BOOLEAN     NOT NULL GENERATED ALWAYS AS (author_display = 'ANONYMOUS') STORED,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (member_id, blocked_member_id, anonymous)
);

-- 탈퇴하고 다시 가입해도 이어지도록 회원이 아니라 학번에 건다. 푼 제한도 이전 기록으로 남긴다
CREATE TABLE community_restriction (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    student_id       VARCHAR(255) NOT NULL,
    restricted_until TIMESTAMPTZ  NOT NULL,
    created_by       VARCHAR(255) NOT NULL,
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    lifted_at        TIMESTAMPTZ,
    lifted_by        VARCHAR(255)
);
CREATE INDEX idx_community_restriction_student ON community_restriction (student_id);
