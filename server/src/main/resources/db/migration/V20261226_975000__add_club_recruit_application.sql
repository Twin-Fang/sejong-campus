-- 세종캠퍼스로 지원서를 받는 모집 글의 질문. 비어 있으면(NULL) 바깥 링크나 글에 적은 방법으로 받는다. 이전 서버는 이 칸을 모르고 그대로 둔다
ALTER TABLE club_post ADD COLUMN apply_questions JSONB;

-- 학번, 이름, 학과, 학년은 회원 정보로 그때그때 채운다. decision은 결과를 보내기(result_sent_at) 전에는 지원자에게 주지 않는다
CREATE TABLE club_recruit_application (
    id             UUID PRIMARY KEY,
    post_id        UUID        NOT NULL REFERENCES club_post (id) ON DELETE CASCADE,
    member_id      UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    answers        JSONB       NOT NULL,
    submitted_at   TIMESTAMPTZ NOT NULL,
    decision       VARCHAR(20),
    memo           VARCHAR(200),
    result_sent_at TIMESTAMPTZ,
    created_at     TIMESTAMPTZ NOT NULL,
    updated_at     TIMESTAMPTZ NOT NULL,
    UNIQUE (post_id, member_id),
    CHECK (result_sent_at IS NULL OR decision IS NOT NULL)
);
CREATE INDEX idx_club_recruit_application_member ON club_recruit_application (member_id);
