-- 사진 피드. 사진은 stored_file(purpose FEED_IMAGE)에 있다. 지운 글도 관리자가 볼 수 있게 줄을 남긴다
CREATE TABLE feed_post (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    member_id  UUID          NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    content    VARCHAR(2000) NOT NULL,
    ratio      VARCHAR(20)   NOT NULL,
    audience   VARCHAR(20)   NOT NULL,
    hidden     BOOLEAN       NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ   NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ
);
CREATE INDEX idx_feed_post_created ON feed_post (created_at DESC, id DESC);
CREATE INDEX idx_feed_post_member ON feed_post (member_id, created_at DESC);

-- 다른 학생의 답글을 남기려고 쓴 학생이 탈퇴해도 줄은 두고 내용만 비운다
CREATE TABLE feed_comment (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id    UUID          NOT NULL REFERENCES feed_post (id) ON DELETE CASCADE,
    member_id  UUID          REFERENCES member (id) ON DELETE SET NULL,
    parent_id  UUID          REFERENCES feed_comment (id) ON DELETE CASCADE,
    content    VARCHAR(1000) NOT NULL,
    hidden     BOOLEAN       NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ   NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ
);
CREATE INDEX idx_feed_comment_post ON feed_comment (post_id, created_at);
CREATE INDEX idx_feed_comment_parent ON feed_comment (parent_id);
CREATE INDEX idx_feed_comment_member ON feed_comment (member_id);

CREATE TABLE feed_post_like (
    post_id    UUID        NOT NULL REFERENCES feed_post (id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (post_id, member_id)
);
CREATE INDEX idx_feed_post_like_member ON feed_post_like (member_id);

CREATE TABLE feed_comment_like (
    comment_id UUID        NOT NULL REFERENCES feed_comment (id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (comment_id, member_id)
);
CREATE INDEX idx_feed_comment_like_member ON feed_comment_like (member_id);

CREATE TABLE feed_save (
    post_id    UUID        NOT NULL REFERENCES feed_post (id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (post_id, member_id)
);
CREATE INDEX idx_feed_save_member ON feed_save (member_id, created_at DESC);

-- 올린 때부터 24시간만 보인다. 하루 더 지나면 줄과 사진(purpose STORY_IMAGE)을 지운다
CREATE TABLE story (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    member_id  UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    content    VARCHAR(100) NOT NULL,
    audience   VARCHAR(20)  NOT NULL,
    hidden     BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ
);
CREATE INDEX idx_story_created ON story (created_at);
CREATE INDEX idx_story_member ON story (member_id);

CREATE TABLE story_view (
    story_id   UUID        NOT NULL REFERENCES story (id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (story_id, member_id)
);
CREATE INDEX idx_story_view_member ON story_view (member_id);

-- 셋 중 하나만 가리킨다. 신고한 학생이 탈퇴해도 신고는 남긴다
CREATE TABLE feed_report (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id    UUID REFERENCES feed_post (id) ON DELETE CASCADE,
    comment_id UUID REFERENCES feed_comment (id) ON DELETE CASCADE,
    story_id   UUID REFERENCES story (id) ON DELETE CASCADE,
    member_id  UUID REFERENCES member (id) ON DELETE SET NULL,
    reason     VARCHAR(20)  NOT NULL,
    detail     VARCHAR(200) NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    handled_at TIMESTAMPTZ,
    handled_by VARCHAR(255),
    CHECK (num_nonnulls(post_id, comment_id, story_id) = 1),
    UNIQUE (post_id, member_id),
    UNIQUE (comment_id, member_id),
    UNIQUE (story_id, member_id)
);
