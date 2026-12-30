-- 공부한 기록. 끝나지 않았으면 ended_at이 비어 있고, confirmed_at(시작하거나 계속하기를 누른 때)부터 3시간이 한도다
CREATE TABLE study_session (
    id           UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    member_id    UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    started_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    confirmed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    -- 한도가 다가온다고 알린 때. 계속하기를 누르면 비운다
    reminded_at  TIMESTAMPTZ,
    ended_at     TIMESTAMPTZ,
    -- 관리자가 지운 때. 되돌리면 비운다
    removed_at   TIMESTAMPTZ,
    CHECK (ended_at >= started_at)
);

-- 회원마다 도는 기록은 하나다
CREATE UNIQUE INDEX uk_study_session_running ON study_session (member_id) WHERE ended_at IS NULL;
CREATE INDEX idx_study_session_member ON study_session (member_id, started_at DESC);
CREATE INDEX idx_study_session_ended ON study_session (ended_at);

-- 순위에 참여한 때와 관리자가 순위에서 뺀 때. 참여를 그만뒀다가 다시 해도 뺀 것은 그대로다
CREATE TABLE study_ranking_member (
    member_id   UUID PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    joined_at   TIMESTAMPTZ,
    excluded_at TIMESTAMPTZ
);
