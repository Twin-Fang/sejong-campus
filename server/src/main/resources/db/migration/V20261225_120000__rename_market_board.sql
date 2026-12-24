-- 장터가 책 말고도 다뤄 게시판의 이름과 설명을 맞춘다. 관리자가 바꾼 값이나 같은 이름의 게시판이 있으면 그대로 둔다
UPDATE community_board SET name = '장터'
WHERE id = '5e1f0a3c-7b24-4c1d-9a60-181000000001' AND name = '책 장터'
  AND NOT EXISTS (SELECT 1 FROM community_board WHERE name = '장터');

UPDATE community_board SET description = '사고팔고, 같이 사고, 같이 먹고, 심부름을 부탁해요'
WHERE id = '5e1f0a3c-7b24-4c1d-9a60-181000000001' AND description = '다 쓴 책을 학생끼리 사고팔아요';
