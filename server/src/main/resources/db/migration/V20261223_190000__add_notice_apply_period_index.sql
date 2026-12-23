-- 홈의 신청 가능·오늘 마감 조회용
CREATE INDEX idx_notice_apply_end ON notice (apply_end);
-- 마감일을 모르는 공지는 최근 게시분만 찾는다
CREATE INDEX idx_notice_undated_published ON notice (published_at) WHERE apply_end IS NULL;
