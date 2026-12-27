-- 이 과목에서 받지 않을 알림의 종류. NotificationKind의 이름이다
ALTER TABLE ecampus_enrollment ADD COLUMN muted_kinds TEXT[] NOT NULL DEFAULT '{}';
-- 과목 이름 아래에 보이지 않을 정보. CourseInfo의 이름이다
ALTER TABLE ecampus_connection ADD COLUMN hidden_info TEXT[] NOT NULL DEFAULT '{}';
