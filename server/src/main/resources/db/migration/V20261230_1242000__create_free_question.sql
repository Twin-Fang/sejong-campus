-- 날마다 주는 무료 AI 질문을 쓴 횟수. 탈퇴하고 다시 가입해도 이어진다. 학번은 알아볼 수 없게 바꾼 값이다
CREATE TABLE free_question (
    student_hash VARCHAR(64) NOT NULL,
    used_on      DATE        NOT NULL,
    used         INTEGER     NOT NULL,
    PRIMARY KEY (used_on, student_hash)
);
