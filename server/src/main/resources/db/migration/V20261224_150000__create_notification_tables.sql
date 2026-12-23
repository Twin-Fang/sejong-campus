-- 한 기기는 마지막에 로그인한 학생에게만 알린다
CREATE TABLE push_device (
    token      VARCHAR(1000) PRIMARY KEY,
    member_id  UUID          NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    platform   VARCHAR(20)   NOT NULL,
    updated_at TIMESTAMPTZ   NOT NULL
);
CREATE INDEX idx_push_device_member ON push_device (member_id);

-- 줄이 없으면 모두 처음 값이다
CREATE TABLE notification_setting (
    member_id UUID PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    enabled   BOOLEAN        NOT NULL DEFAULT TRUE,
    -- 학생이 바꾼 종류만 담는다
    options   JSONB          NOT NULL DEFAULT '{}',
    -- 비어 있으면 회원의 관심 분야를 그대로 따른다
    interests VARCHAR(255)[],
    keywords  JSONB          NOT NULL DEFAULT '[]'
);
