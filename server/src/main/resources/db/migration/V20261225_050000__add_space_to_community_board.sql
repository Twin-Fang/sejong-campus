-- 게시판 하나는 공간(대학, 대학원, 새내기) 하나와 주제 하나다. 배포 중에는 이전 서버가 이 칸 없이 게시판을 만들어 비워 둘 수 있게 한다
ALTER TABLE community_board
    ADD COLUMN space VARCHAR(20),
    ADD COLUMN topic VARCHAR(20);

-- 관리자가 이름을 바꿨을 수 있어 이름으로 찾지 않는다. 책 장터는 공간에 넣지 않는다
UPDATE community_board
SET space = CASE
        WHEN id = '5e1f0a3c-7b24-4c1d-9a60-174000000001' THEN 'GRADUATE'
        WHEN freshman_only THEN 'FRESHMAN'
        ELSE 'UNIVERSITY' END,
    topic = CASE WHEN freshman_only THEN '자유' ELSE name END
WHERE id <> '5e1f0a3c-7b24-4c1d-9a60-181000000001';

-- 먼저 설치한 앱은 이름만 보여 줘서 이름에도 공간을 적는다
UPDATE community_board SET name = '새내기 자유'
WHERE name = '신입생' AND freshman_only
  AND NOT EXISTS (SELECT 1 FROM community_board WHERE name = '새내기 자유');

INSERT INTO community_board (name, description, sort_order, freshman_only, space, topic)
SELECT v.name, v.description, (SELECT coalesce(max(sort_order), 0) FROM community_board) + v.position, v.space = 'FRESHMAN', v.space, v.topic
FROM (VALUES
    (1, '새내기 자유', '새내기끼리 편하게 이야기해요', 'FRESHMAN', '자유'),
    (2, '새내기 질문', '새내기가 궁금한 것을 물어봐요', 'FRESHMAN', '질문'),
    (3, '대학원 자유', '대학원 생활을 편하게 이야기해요', 'GRADUATE', '자유'),
    (4, '대학원 질문', '대학원 진학과 연구에서 궁금한 것을 물어봐요', 'GRADUATE', '질문')
) AS v (position, name, description, space, topic)
WHERE NOT EXISTS (SELECT 1 FROM community_board b WHERE b.space = v.space AND b.topic = v.topic)
ON CONFLICT (name) DO UPDATE
SET space = excluded.space, topic = excluded.topic, freshman_only = excluded.freshman_only;

-- 대학원 공간에서 자유, 질문 다음에 보인다
UPDATE community_board SET sort_order = (SELECT max(sort_order) + 1 FROM community_board)
WHERE id = '5e1f0a3c-7b24-4c1d-9a60-174000000001';
