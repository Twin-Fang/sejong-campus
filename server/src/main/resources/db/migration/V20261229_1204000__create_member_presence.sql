-- 학생이 마지막으로 접속한 때. 자주 바뀌어서 회원 표와 나눠 둔다
CREATE TABLE member_presence (
    member_id    UUID        PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    last_seen_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX member_presence_last_seen_at_idx ON member_presence (last_seen_at);
