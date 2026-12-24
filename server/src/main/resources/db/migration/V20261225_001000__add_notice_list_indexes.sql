-- 최신순 목록에 쓴다. 신청 가능 목록에서 여러 게시판에 올라온 같은 공지를 게시일로 찾을 때도 쓴다
CREATE INDEX idx_notice_latest ON notice (published_at DESC, created_at DESC, id DESC);
-- 분야별 최신순 목록에 쓴다. 분야만 있는 인덱스를 대신한다
CREATE INDEX idx_notice_category_latest ON notice (category, published_at DESC, created_at DESC, id DESC);
DROP INDEX idx_notice_category;
