-- 글쓴이가 내보낸 학생을 다시 참여할 수 있게 푼 때. 비어 있으면 아직 막혀 있다. 내보낸 기록은 지우지 않는다
ALTER TABLE gathering_removal ADD COLUMN restored_at TIMESTAMPTZ;
