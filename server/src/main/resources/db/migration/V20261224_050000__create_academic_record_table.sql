-- 행이 있으면 성적을 받는 데 동의한 회원이다. 동의를 철회하면 행을 지운다
CREATE TABLE academic_record (
    member_id    UUID PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    consented_at TIMESTAMPTZ NOT NULL,
    data         JSONB,
    fetched_at   TIMESTAMPTZ
);
