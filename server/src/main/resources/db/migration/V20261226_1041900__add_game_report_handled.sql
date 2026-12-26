-- 처리 전인 신고는 handled_at이 비어 있다
ALTER TABLE game_report ADD COLUMN handled_at TIMESTAMPTZ;
ALTER TABLE game_report ADD COLUMN handled_by VARCHAR(255);
