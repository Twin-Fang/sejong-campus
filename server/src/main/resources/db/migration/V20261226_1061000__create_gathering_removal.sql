-- 같이 하기에서 글쓴이가 함께하는 학생을 내보낸 기록. 관리자만 본다. 내보낸 사람은 언제나 글쓴이라 따로 적지 않는다.
-- 내보낸 학생이 탈퇴하면 누구인지만 비운다
CREATE TABLE gathering_removal (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    post_id    UUID        NOT NULL REFERENCES gathering (post_id) ON DELETE CASCADE,
    member_id  UUID        REFERENCES member (id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_gathering_removal_post ON gathering_removal (post_id);
CREATE INDEX idx_gathering_removal_member ON gathering_removal (member_id);
