-- AI가 정리한 졸업까지의 할 일. 만들 때 보낸 자료를 함께 두고, 자료가 달라지면 다시 만든다
ALTER TABLE academic_record ADD COLUMN plan JSONB;
