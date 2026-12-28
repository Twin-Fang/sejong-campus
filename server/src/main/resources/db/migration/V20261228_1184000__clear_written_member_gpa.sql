-- 직전 학기 평점을 학교에서 받은 성적으로 채우면서, 전에 직접 적어 둔 값이 먼저 쓰이지 않게 한 번 비운다
UPDATE member SET gpa = NULL WHERE gpa IS NOT NULL;
