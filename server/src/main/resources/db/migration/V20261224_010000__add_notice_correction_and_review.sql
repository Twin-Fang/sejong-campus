-- 관리자가 고친 공지는 category·apply_start·apply_end를 다시 정하지 않는다
ALTER TABLE notice
    ADD COLUMN corrected_at TIMESTAMPTZ,
    ADD COLUMN corrected_by VARCHAR(255);
-- 관리자가 처리한 건만 저장한다. id는 비교한 값으로 만들어 값이 바뀌면 새 건이 된다
CREATE TABLE notice_review (
    id         UUID PRIMARY KEY,
    type       VARCHAR(50)  NOT NULL,
    status     VARCHAR(50)  NOT NULL,
    notice_ids JSONB        NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL,
    handled_at TIMESTAMPTZ  NOT NULL,
    handled_by VARCHAR(255) NOT NULL
);
CREATE INDEX idx_notice_review_status_handled_at ON notice_review (status, handled_at DESC);
