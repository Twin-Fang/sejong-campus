-- 미니게임. 혼자 하는 게임은 서버에 아무것도 남기지 않는다. 줄이 없는 게임은 켜져 있는 것으로 본다
CREATE TABLE game_setting (
    game       VARCHAR(10) PRIMARY KEY,
    enabled    BOOLEAN     NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 점심 메뉴 추천의 종류와 음식. 음식은 지우지 않고 숨긴다.
-- art는 화면이 가진 음식 그림의 이름이고, 관리자가 올린 그림(stored_file의 GAME_FOOD_IMAGE)이 있으면 그것을 보인다
CREATE TABLE game_food_category (
    id         UUID PRIMARY KEY    DEFAULT gen_random_uuid(),
    name       VARCHAR(8) NOT NULL UNIQUE,
    sort_order INT GENERATED ALWAYS AS IDENTITY
);
CREATE TABLE game_food (
    id          UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    category_id UUID        NOT NULL REFERENCES game_food_category (id),
    name        VARCHAR(12) NOT NULL UNIQUE,
    art         VARCHAR(20),
    hidden      BOOLEAN     NOT NULL DEFAULT FALSE,
    sort_order  INT GENERATED ALWAYS AS IDENTITY,
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_game_food_category ON game_food (category_id);

-- 같이 하는 방. 방장은 지금 있는 사람 가운데 가장 먼저 들어온 사람이라 따로 적지 않는다.
-- active_at은 만들었거나 마지막으로 돌린 때이고, 24시간이 지나면 닫힌 것으로 본다. closed_at은 앞날일 수 있다(이번 결과까지 보이고 닫는다).
-- version은 방이 바뀔 때마다 커져서 화면이 새로 받을지 정한다. result_cleared면 고른 것을 바꿔서 마지막 결과를 치웠다는 뜻이다
CREATE TABLE game_room (
    id             UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    code           VARCHAR(4)  NOT NULL UNIQUE,
    name           VARCHAR(20) NOT NULL,
    game           VARCHAR(10) NOT NULL,
    setup          JSONB       NOT NULL,
    creator_id     UUID        REFERENCES member (id) ON DELETE SET NULL,
    version        BIGINT      NOT NULL DEFAULT 1,
    result_cleared BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    active_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    closed_at      TIMESTAMPTZ,
    close_reason   VARCHAR(100)
);
CREATE INDEX idx_game_room_active ON game_room (active_at);
CREATE INDEX idx_game_room_creator ON game_room (creator_id);

-- 방에서 쓰는 이름만 방에 보인다. 어느 학생인지는 관리자만 본다. 나가면 left_at을 적는다
CREATE TABLE game_participant (
    id        UUID PRIMARY KEY    DEFAULT gen_random_uuid(),
    room_id   UUID       NOT NULL REFERENCES game_room (id) ON DELETE CASCADE,
    member_id UUID       NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    name      VARCHAR(6) NOT NULL,
    joined_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    left_at   TIMESTAMPTZ,
    UNIQUE (room_id, member_id)
);
CREATE UNIQUE INDEX uq_game_participant_name ON game_participant (room_id, name) WHERE left_at IS NULL;
CREATE INDEX idx_game_participant_member ON game_participant (member_id);

-- 서버가 정한 결과. starts_at 전에는 결과를 아무에게도 주지 않는다
CREATE TABLE game_spin (
    room_id   UUID         NOT NULL REFERENCES game_room (id) ON DELETE CASCADE,
    number    INT          NOT NULL,
    game      VARCHAR(10)  NOT NULL,
    result    JSONB        NOT NULL,
    title     VARCHAR(100) NOT NULL,
    detail    VARCHAR(100) NOT NULL,
    starts_at TIMESTAMPTZ  NOT NULL,
    ends_at   TIMESTAMPTZ  NOT NULL,
    PRIMARY KEY (room_id, number)
);

CREATE TABLE game_report (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_id    UUID         NOT NULL REFERENCES game_room (id) ON DELETE CASCADE,
    member_id  UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    reason     VARCHAR(30)  NOT NULL,
    detail     VARCHAR(200) NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    UNIQUE (room_id, member_id)
);
CREATE INDEX idx_game_report_member ON game_report (member_id);

-- 채팅방에 보낸 미니게임. 방이 사라져도 남게 그때의 이름과 결과를 그대로 담는다. 이 칸을 모르는 화면은 content를 보인다
ALTER TABLE chat_message ADD COLUMN game JSONB;

INSERT INTO game_food_category (name)
SELECT name FROM unnest(ARRAY ['한식', '분식', '중식', '일식', '양식', '아시아', '간단히']) WITH ORDINALITY AS t (name, i) ORDER BY i;

INSERT INTO game_food (category_id, name, art)
SELECT c.id, f.name, f.art
FROM (VALUES
    (1, '한식', '비빔밥', 'BIBIMBAP'), (2, '한식', '제육덮밥', 'JEYUK'), (3, '한식', '국밥', 'GUKBAP'), (4, '한식', '김치찌개', 'KIMCHI_STEW'),
    (5, '한식', '된장찌개', 'SOYBEAN_STEW'), (6, '한식', '순두부찌개', NULL), (7, '한식', '부대찌개', NULL), (8, '한식', '불고기', NULL),
    (9, '한식', '삼겹살', NULL), (10, '한식', '냉면', NULL), (11, '한식', '칼국수', NULL), (12, '한식', '갈비탕', NULL),
    (13, '한식', '삼계탕', NULL), (14, '한식', '쌈밥', NULL),
    (15, '분식', '떡볶이', 'TTEOKBOKKI'), (16, '분식', '김밥', 'GIMBAP'), (17, '분식', '라면', 'RAMYEON'), (18, '분식', '순대', NULL),
    (19, '분식', '튀김', NULL), (20, '분식', '쫄면', NULL), (21, '분식', '만두', NULL),
    (22, '중식', '짜장면', 'JAJANGMYEON'), (23, '중식', '짬뽕', 'JJAMPPONG'), (24, '중식', '마라탕', 'MALATANG'), (25, '중식', '볶음밥', NULL),
    (26, '중식', '탕수육', NULL), (27, '중식', '마파두부', NULL),
    (28, '일식', '초밥', 'SUSHI'), (29, '일식', '돈가스', 'DONKATSU'), (30, '일식', '우동', 'UDON'), (31, '일식', '라멘', NULL),
    (32, '일식', '카레라이스', 'CURRY'), (33, '일식', '규동', NULL), (34, '일식', '메밀소바', NULL),
    (35, '양식', '파스타', 'PASTA'), (36, '양식', '햄버거', 'BURGER'), (37, '양식', '피자', NULL), (38, '양식', '스테이크', NULL),
    (39, '양식', '리소토', NULL), (40, '양식', '오므라이스', NULL),
    (41, '아시아', '쌀국수', 'PHO'), (42, '아시아', '팟타이', NULL), (43, '아시아', '분짜', NULL), (44, '아시아', '나시고렝', NULL),
    (45, '아시아', '월남쌈', NULL), (46, '아시아', '똠얌꿍', NULL),
    (47, '간단히', '샌드위치', 'SANDWICH'), (48, '간단히', '토스트', NULL), (49, '간단히', '샐러드', NULL), (50, '간단히', '컵밥', NULL),
    (51, '간단히', '주먹밥', NULL), (52, '간단히', '베이글', NULL)) AS f (i, category, name, art)
JOIN game_food_category c ON c.name = f.category
ORDER BY f.i;
