-- 탈퇴하고 다시 가입해도 이어지도록 회원이 아니라 학번에 건다. 푼 정지도 이전 제재로 남긴다
CREATE TABLE suspension (
    id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    student_id   VARCHAR(255) NOT NULL,
    scope        VARCHAR(20)  NOT NULL,
    reason       VARCHAR(200) NOT NULL,
    suspended_by VARCHAR(255) NOT NULL,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    -- 비어 있으면 영구 정지다
    ends_at      TIMESTAMPTZ,
    lifted_at    TIMESTAMPTZ,
    lifted_by    VARCHAR(255)
);
CREATE INDEX idx_suspension_student ON suspension (student_id, created_at DESC);

CREATE TABLE admin_action (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    admin_name VARCHAR(255) NOT NULL,
    type       VARCHAR(30)  NOT NULL,
    student_id VARCHAR(255) NOT NULL,
    detail     TEXT         NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- 관리자가 오늘 질문 횟수를 초기화한 시각. 질문 기록은 남기고 이 뒤의 질문만 센다
ALTER TABLE member ADD COLUMN question_reset_at TIMESTAMPTZ;

-- 회원과 질문이 늘어도 목록을 빨리 나눠 읽는다
CREATE INDEX idx_member_consented ON member (consented_at DESC);
CREATE INDEX idx_question_history_created ON question_history (created_at DESC);
