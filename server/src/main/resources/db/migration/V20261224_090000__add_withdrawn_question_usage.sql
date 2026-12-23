-- 탈퇴하고 다시 가입해도 그날 쓴 질문 횟수가 이어지도록 남긴다. 지난 날짜 줄은 다음 탈퇴 때 지운다
CREATE TABLE withdrawn_question_usage (
    student_id TEXT    NOT NULL,
    used_on    DATE        NOT NULL,
    used       INTEGER     NOT NULL,
    PRIMARY KEY (student_id, used_on)
);
