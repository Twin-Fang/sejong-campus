-- 한 학생이 좋아요와 싫어요를 함께 누를 수 없게 한 줄에 둔다
ALTER TABLE exam_like ADD COLUMN disliked BOOLEAN NOT NULL DEFAULT false;
