-- 저장했거나 마지막으로 알린 때의 마감일. 지금 마감일과 다르면 바뀐 것이다
ALTER TABLE saved_notice ADD COLUMN known_apply_end DATE;
UPDATE saved_notice s SET known_apply_end = n.apply_end FROM notice n WHERE n.id = s.notice_id;

-- 관리자가 보낸 서비스 공지
CREATE TABLE service_message (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title      VARCHAR(50)  NOT NULL,
    body       VARCHAR(200) NOT NULL,
    sent_by    VARCHAR(255) NOT NULL,
    recipients INTEGER      NOT NULL DEFAULT 0,
    delivered  INTEGER      NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- 알림함. 같은 sent_key로는 한 학생에게 한 번만 알린다
CREATE TABLE notification (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    member_id  UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    type       VARCHAR(30)  NOT NULL,
    sent_key   VARCHAR(100) NOT NULL,
    title      TEXT         NOT NULL,
    body       TEXT         NOT NULL,
    read_at    TIMESTAMPTZ,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    UNIQUE (member_id, sent_key)
);
CREATE INDEX idx_notification_member ON notification (member_id, created_at DESC);

CREATE TABLE notification_notice (
    notification_id UUID    NOT NULL REFERENCES notification (id) ON DELETE CASCADE,
    notice_id       UUID    NOT NULL REFERENCES notice (id) ON DELETE CASCADE,
    position        INTEGER NOT NULL,
    PRIMARY KEY (notification_id, notice_id)
);

-- 끝까지 보낸 예약 발송. 서버를 다시 켜도 다시 보내지 않는다
CREATE TABLE notification_run (
    run_key     VARCHAR(50) PRIMARY KEY,
    finished_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
