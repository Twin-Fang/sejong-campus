-- 하루에 한 번만 일일 보상을 주려고 마지막으로 준 날을 남긴다. 탈퇴하고 다시 가입해도 이어진다. 학번은 알아볼 수 없게 바꾼 값이다
CREATE TABLE daily_credit_grant (
    student_hash VARCHAR(64) PRIMARY KEY,
    granted_on   DATE        NOT NULL
);
