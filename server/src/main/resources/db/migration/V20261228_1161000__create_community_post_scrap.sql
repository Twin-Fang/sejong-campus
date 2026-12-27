CREATE TABLE community_post_scrap (
    post_id    UUID        NOT NULL REFERENCES community_post (id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (post_id, member_id)
);

CREATE INDEX idx_community_post_scrap_member ON community_post_scrap (member_id, created_at DESC);
