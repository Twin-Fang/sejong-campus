-- 같이 할 사람을 모으는 글의 게시판. 장터처럼 공간이 없어 커뮤니티의 게시판 목록에는 보이지 않는다
INSERT INTO community_board (id, name, description, sort_order)
SELECT '5e1f0a3c-7b24-4c1d-9a60-987000000001',
       CASE WHEN EXISTS (SELECT 1 FROM community_board WHERE name = '같이 하기') THEN '같이 하기 모집' ELSE '같이 하기' END,
       '밥, 택시, 프로젝트, 스터디를 같이할 사람을 모아요', coalesce(max(sort_order), 0) + 1
FROM community_board;

-- 모집 글은 커뮤니티 글이다. 신고, 차단, 숨기기를 그대로 쓰고 모으는 정보만 여기에 둔다.
-- capacity는 글쓴이도 센다. deadline은 만나서 하는 종류(MEAL, TAXI, HOBBY)면 만나는 시각, 나머지는 모집을 마치는 때다.
-- departure부터 fare까지는 TAXI에만, course_year부터 section까지는 COURSE에만 있다
CREATE TABLE gathering (
    post_id       UUID PRIMARY KEY REFERENCES community_post (id) ON DELETE CASCADE,
    type          VARCHAR(20) NOT NULL,
    approval      BOOLEAN     NOT NULL,
    capacity      INT         NOT NULL CHECK (capacity >= 2),
    deadline      TIMESTAMPTZ NOT NULL,
    place         VARCHAR(50) NOT NULL DEFAULT '',
    closed_at     TIMESTAMPTZ,
    reminded_at   TIMESTAMPTZ,
    departure     VARCHAR(30),
    destination   VARCHAR(30),
    fare          INT CHECK (fare > 0),
    course_year   INT,
    course_term   VARCHAR(10),
    course_number VARCHAR(20),
    course_name   VARCHAR(100),
    section       VARCHAR(10),
    section_only  BOOLEAN     NOT NULL DEFAULT FALSE
);
CREATE INDEX idx_gathering_deadline ON gathering (deadline);

CREATE TABLE gathering_role (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id    UUID        NOT NULL REFERENCES gathering (post_id) ON DELETE CASCADE,
    name       VARCHAR(20) NOT NULL,
    capacity   INT         NOT NULL CHECK (capacity >= 1),
    sort_order INT         NOT NULL,
    UNIQUE (post_id, name)
);

-- selected가 참이면 함께하는 학생, 거짓이면 지원하고 기다리는 학생이다. 바로 참여하는 글은 처음부터 참이다
CREATE TABLE gathering_participant (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id    UUID         NOT NULL REFERENCES gathering (post_id) ON DELETE CASCADE,
    member_id  UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    role_id    UUID         REFERENCES gathering_role (id),
    message    VARCHAR(300) NOT NULL DEFAULT '',
    selected   BOOLEAN      NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    UNIQUE (post_id, member_id)
);
CREATE INDEX idx_gathering_participant_member ON gathering_participant (member_id);
CREATE INDEX idx_gathering_participant_role ON gathering_participant (role_id);

-- 장터의 같이 먹기를 옮긴다. 글, 참여, 채팅방의 번호는 그대로다. 되돌릴 수 있게 장터 표의 원래 줄은 지우지 않는다
INSERT INTO gathering (post_id, type, approval, capacity, deadline, place, closed_at)
SELECT i.post_id, 'MEAL', FALSE, greatest(coalesce(i.capacity, 2), 2), coalesce(i.deadline, p.created_at), i.place,
       CASE WHEN i.status = 'SOLD' THEN now() END
FROM market_item i JOIN community_post p ON p.id = i.post_id
WHERE i.type = 'MEAL';

INSERT INTO gathering_participant (id, post_id, member_id, selected, created_at)
SELECT a.id, a.post_id, a.member_id, TRUE, a.created_at
FROM market_participant a JOIN market_item i ON i.post_id = a.post_id
WHERE i.type = 'MEAL';

UPDATE community_post p SET board_id = '5e1f0a3c-7b24-4c1d-9a60-987000000001'
FROM market_item i WHERE i.post_id = p.id AND i.type = 'MEAL';

UPDATE chat_room r SET kind = 'GATHER_GROUP'
FROM market_item i WHERE i.post_id = r.target_id AND i.type = 'MEAL' AND r.kind = 'MARKET_GROUP';

-- 받아 둔 알림을 눌러도 옮긴 글이 열린다
UPDATE notification n SET path = '/community/gather/' || i.post_id
FROM market_item i WHERE i.type = 'MEAL' AND n.path = '/market/' || i.post_id;

UPDATE community_board SET description = '사고팔고, 같이 사고, 심부름을 부탁해요'
WHERE id = '5e1f0a3c-7b24-4c1d-9a60-181000000001' AND description = '사고팔고, 같이 사고, 같이 먹고, 심부름을 부탁해요';

-- 어느 글을 처리한 기록인지. 같이 하기의 글에만 적고 나머지는 비어 있다
ALTER TABLE admin_action ADD COLUMN target_id UUID;
CREATE INDEX idx_admin_action_target ON admin_action (target_id) WHERE target_id IS NOT NULL;
