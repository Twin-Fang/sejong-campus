-- 스토리에 얹은 눌러서 답하는 스티커. 그림은 사진에 없고 화면이 이 줄로 그린다. 자리와 크기는 사진에 대한 비율이고 x와 y는 가운데다
CREATE TABLE story_sticker (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    story_id   UUID             NOT NULL REFERENCES story (id) ON DELETE CASCADE,
    type       VARCHAR(20)      NOT NULL,
    x          DOUBLE PRECISION NOT NULL,
    y          DOUBLE PRECISION NOT NULL,
    width      DOUBLE PRECISION NOT NULL,
    height     DOUBLE PRECISION NOT NULL,
    rotation   DOUBLE PRECISION NOT NULL,
    style      SMALLINT         NOT NULL,
    sort_order SMALLINT         NOT NULL,
    -- 언급한 친구. 탈퇴하면 언급도 사라진다
    member_id  UUID REFERENCES member (id) ON DELETE CASCADE,
    text       VARCHAR(100)     NOT NULL DEFAULT '',
    url        VARCHAR(500),
    emoji      VARCHAR(50),
    options    TEXT[]           NOT NULL DEFAULT '{}'
);
CREATE INDEX idx_story_sticker_story ON story_sticker (story_id);
CREATE INDEX idx_story_sticker_member ON story_sticker (member_id) WHERE member_id IS NOT NULL;

-- 스티커에 한 답. 설문은 고른 보기의 순서, 이모지 막대는 0~100을 value에, 질문은 content에 적는다. 지운 질문의 답도 신고를 확인할 수 있게 줄을 남긴다
CREATE TABLE story_sticker_answer (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sticker_id UUID         NOT NULL REFERENCES story_sticker (id) ON DELETE CASCADE,
    member_id  UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    value      SMALLINT,
    content    VARCHAR(300) NOT NULL DEFAULT '',
    hidden     BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ
);
-- 질문이 아니면 한 사람에 하나다
CREATE UNIQUE INDEX uq_story_sticker_answer_once ON story_sticker_answer (sticker_id, member_id) WHERE content = '';
CREATE INDEX idx_story_sticker_answer_sticker ON story_sticker_answer (sticker_id, created_at DESC);
CREATE INDEX idx_story_sticker_answer_member ON story_sticker_answer (member_id);

-- 질문의 답도 신고한다. 넷 중 하나만 가리킨다
ALTER TABLE feed_report ADD COLUMN answer_id UUID REFERENCES story_sticker_answer (id) ON DELETE CASCADE;
ALTER TABLE feed_report DROP CONSTRAINT feed_report_check;
ALTER TABLE feed_report ADD CONSTRAINT feed_report_check CHECK (num_nonnulls(post_id, comment_id, story_id, answer_id) = 1);
ALTER TABLE feed_report ADD UNIQUE (answer_id, member_id);
