-- 책 장터의 판매 글은 커뮤니티 글이다. 댓글, 신고, 차단을 그대로 쓰고 판매 정보만 여기에 둔다
INSERT INTO community_board (id, name, description, sort_order)
VALUES ('5e1f0a3c-7b24-4c1d-9a60-181000000001', '책 장터', '다 쓴 책을 학생끼리 사고팔아요',
        (SELECT coalesce(max(sort_order), 0) + 1 FROM community_board));

CREATE TABLE market_item (
    post_id    UUID PRIMARY KEY REFERENCES community_post (id) ON DELETE CASCADE,
    course     VARCHAR(50) NOT NULL,
    price      INTEGER     NOT NULL CHECK (price >= 0),
    condition  VARCHAR(20) NOT NULL,
    place      VARCHAR(50) NOT NULL,
    status     VARCHAR(20) NOT NULL
);
