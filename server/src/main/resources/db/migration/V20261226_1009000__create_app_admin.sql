-- 앱에서 관리 기능을 쓸 학생. 탈퇴하면 함께 지워지고, 다시 가입해도 웹에서 새로 등록해야 한다
CREATE TABLE app_admin (
    member_id      UUID PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    registered_by  VARCHAR(255) NOT NULL,
    registered_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    last_opened_at TIMESTAMPTZ
);
