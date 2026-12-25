-- 학생이 지운 글도 관리자가 볼 수 있게 줄을 남긴다. 비어 있으면 지우지 않은 글이다
ALTER TABLE community_post ADD COLUMN deleted_at TIMESTAMPTZ;
ALTER TABLE course_review ADD COLUMN deleted_at TIMESTAMPTZ;
ALTER TABLE club_post ADD COLUMN deleted_at TIMESTAMPTZ;
ALTER TABLE showcase ADD COLUMN deleted_at TIMESTAMPTZ;

-- 지운 글에 딸려 있어 저장소에서 지우지 않는 파일. deleted_at도 함께 적혀 있어 학생에게는 지운 파일과 같다
ALTER TABLE stored_file ADD COLUMN kept BOOLEAN NOT NULL DEFAULT FALSE;
