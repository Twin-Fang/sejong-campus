-- 고르지 않아도 되는 항목이라 전에 쓴 강의평과 이전 앱이 올린 강의평은 비어 있다
ALTER TABLE course_review
    ADD COLUMN teamwork   VARCHAR(20),
    ADD COLUMN grading    VARCHAR(20),
    ADD COLUMN attendance VARCHAR(20),
    ADD COLUMN term_year  INTEGER,
    ADD COLUMN term_code  VARCHAR(10),
    ADD COLUMN term_name  VARCHAR(20);
