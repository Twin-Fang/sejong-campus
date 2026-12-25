-- 비어 있으면 아직 홈을 꾸미지 않은 회원이다
ALTER TABLE member ADD COLUMN home_layout JSONB;
