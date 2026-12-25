-- 문의에는 학생을 알 수 있는 내용이 있을 수 있어 탈퇴하면 함께 지운다. 답변은 하나만 남긴다
CREATE TABLE inquiry (
    id          UUID PRIMARY KEY,
    member_id   UUID          NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    type        VARCHAR(20)   NOT NULL,
    content     VARCHAR(2000) NOT NULL,
    client      VARCHAR(50),
    device      VARCHAR(100),
    screen      VARCHAR(100),
    status      VARCHAR(20)   NOT NULL,
    answer      VARCHAR(2000),
    answered_at TIMESTAMPTZ,
    answered_by VARCHAR(255),
    handled_at  TIMESTAMPTZ,
    handled_by  VARCHAR(255),
    version     BIGINT        NOT NULL DEFAULT 0,
    created_at  TIMESTAMPTZ   NOT NULL,
    updated_at  TIMESTAMPTZ   NOT NULL
);
CREATE INDEX idx_inquiry_member ON inquiry (member_id, created_at DESC);
CREATE INDEX idx_inquiry_status ON inquiry (status, created_at DESC);
