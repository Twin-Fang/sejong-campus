-- 관리자 알림을 받는 사람. 학번은 푸시를 보낼 앱 계정을 찾는 데만 쓰고, 관리자 로그인과는 이어지지 않는다
CREATE TABLE alert_contact (
    id           UUID PRIMARY KEY,
    name         VARCHAR(30)  NOT NULL,
    email        VARCHAR(255) NOT NULL,
    student_id   VARCHAR(20)  NOT NULL,
    mail_enabled BOOLEAN      NOT NULL,
    push_enabled BOOLEAN      NOT NULL,
    created_at   TIMESTAMPTZ  NOT NULL,
    updated_at   TIMESTAMPTZ  NOT NULL
);

-- 급한 일을 마지막으로 알린 때와, 그 뒤로 알리지 않고 넘긴 횟수
CREATE TABLE alert_cooldown (
    alert_key VARCHAR(200) PRIMARY KEY,
    sent_at   TIMESTAMPTZ NOT NULL,
    skipped   INTEGER     NOT NULL DEFAULT 0
);
