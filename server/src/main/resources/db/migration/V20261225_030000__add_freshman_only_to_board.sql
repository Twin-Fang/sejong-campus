-- 그해에 입학한 학번만 글을 쓰는 게시판
ALTER TABLE community_board ADD COLUMN freshman_only BOOLEAN NOT NULL DEFAULT false;

UPDATE community_board SET freshman_only = true WHERE name = '신입생';
