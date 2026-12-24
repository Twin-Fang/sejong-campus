-- 학기마다 하나인 대표 시간표. 고르지 않은 학기는 처음 만든 시간표를 대표로 본다
ALTER TABLE timetable ADD COLUMN is_main BOOLEAN NOT NULL DEFAULT FALSE;
