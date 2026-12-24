-- 연구실 모집 글은 커뮤니티 글이다. 댓글, 신고, 차단, 첨부 파일을 그대로 쓰고 연구실 정보만 여기에 둔다
INSERT INTO community_board (id, name, description, sort_order)
VALUES ('5e1f0a3c-7b24-4c1d-9a60-174000000001', '연구실 모집', '연구실이 연구생을 찾고 연구를 알려요',
        (SELECT coalesce(max(sort_order), 0) + 1 FROM community_board));

-- professor는 다시 수집할 때 통째로 바뀌어 외래 키를 걸지 않는다. 교수가 목록에서 빠져도 글이 남게 이름과 학과를 복사해 둔다
CREATE TABLE lab_post (
    post_id         UUID PRIMARY KEY REFERENCES community_post (id) ON DELETE CASCADE,
    type            VARCHAR(20)  NOT NULL,
    professor_key   VARCHAR(32)  NOT NULL,
    professor_name  TEXT         NOT NULL,
    department      TEXT         NOT NULL,
    research_field  VARCHAR(200) NOT NULL,
    targets         TEXT[]       NOT NULL,
    starts_on       DATE,
    ends_on         DATE,
    apply_method    VARCHAR(500) NOT NULL,
    CHECK (ends_on >= starts_on)
);
