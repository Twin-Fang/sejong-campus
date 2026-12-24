-- 책 장터를 중고거래, 공동구매, 같이 먹기, 심부름으로 넓힌다
-- 배포 중에는 이전 서버가 새 칸 없이 책을 올린다. 기본값이 있어 그 글도, 있던 글도 중고 책이 된다
ALTER TABLE market_item
    ADD COLUMN type      VARCHAR(20) NOT NULL DEFAULT 'USED_GOODS',
    ADD COLUMN category  VARCHAR(20) DEFAULT 'BOOK',
    ADD COLUMN brand_new BOOLEAN     NOT NULL DEFAULT FALSE,
    ADD COLUMN link_url  VARCHAR(500),
    ADD COLUMN capacity  INTEGER,
    ADD COLUMN deadline  TIMESTAMPTZ;

-- 공동구매와 같이 먹기에 참여하거나 심부름에 지원한 학생. selected는 심부름을 맡은 한 명이다
CREATE TABLE market_participant (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id    UUID        NOT NULL REFERENCES market_item (post_id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    selected   BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (post_id, member_id)
);
CREATE INDEX idx_market_participant_member ON market_participant (member_id);
