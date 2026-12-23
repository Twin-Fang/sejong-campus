CREATE TABLE saved_notice (
    member_id UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    notice_id UUID        NOT NULL REFERENCES notice (id) ON DELETE CASCADE,
    saved_at  TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (member_id, notice_id)
);

CREATE TABLE notice_view (
    member_id UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    notice_id UUID        NOT NULL REFERENCES notice (id) ON DELETE CASCADE,
    viewed_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (member_id, notice_id)
);
