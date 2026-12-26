-- 총학생회 같은 단체의 이름으로 올린 소식. 동아리는 지금처럼 club_id에 적는다.
-- 단체의 소식은 member_id를 비우고 실제로 올린 학생을 posted_by에 적는다. 이전 서버는 member_id의 학생을 올린 이름으로 보이므로
-- 올린 학생이 드러나지 않고 세종캠퍼스로 보인다. posted_by는 같은 단체를 맡은 학생과 관리자에게만 보인다
ALTER TABLE student_news ADD COLUMN group_id UUID REFERENCES entry_group (id) ON DELETE CASCADE;
ALTER TABLE student_news ADD COLUMN posted_by UUID REFERENCES member (id) ON DELETE SET NULL;
ALTER TABLE student_news ADD CHECK (group_id IS NULL OR (club_id IS NULL AND member_id IS NULL));
ALTER TABLE student_news ADD CHECK (group_id IS NOT NULL OR posted_by IS NULL);
CREATE INDEX idx_student_news_group ON student_news (group_id) WHERE group_id IS NOT NULL;
CREATE INDEX idx_student_news_posted_by ON student_news (posted_by, created_at) WHERE posted_by IS NOT NULL;

-- 이전 서버가 승인하면 member_id를 student_news로 옮긴다. 그래서 단체의 것은 여기서도 비워 둔다
ALTER TABLE student_news_edit ADD COLUMN posted_by UUID REFERENCES member (id) ON DELETE SET NULL;
CREATE INDEX idx_student_news_edit_posted_by ON student_news_edit (posted_by) WHERE posted_by IS NOT NULL;
