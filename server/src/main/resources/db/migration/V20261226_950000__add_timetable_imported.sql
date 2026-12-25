-- 학교의 수강 내역에서 가져온 시간표인지. 가져온 것은 학기마다 하나다
ALTER TABLE timetable ADD COLUMN imported BOOLEAN NOT NULL DEFAULT FALSE;
CREATE UNIQUE INDEX timetable_imported_idx ON timetable (member_id, year, term_code) WHERE imported;
