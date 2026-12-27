-- 모집을 시작하고 마감하는 시각(한국 시간). 비어 있으면 시작하는 날 0시부터 끝나는 날이 다 지날 때까지다. 이전 서버는 두 칸을 모르고 그대로 둔다
ALTER TABLE club_post ADD COLUMN starts_time TIME(0), ADD COLUMN ends_time TIME(0);

-- 초대 링크로 가입 신청을 받는지. 꺼도 invite_code는 그대로 둔다. join_closed_by가 비어 있으면 켜져 있고, MANUAL은 사람이, RECRUIT_END는 모집이 끝나서 끈 것이다.
-- join_opened_at은 마지막으로 켠 때다. 그 뒤에 끝난 모집이 있으면 읽을 때 꺼진 것으로 계산한다. 이전 서버는 두 칸을 모르고 그대로 둔다
ALTER TABLE club ADD COLUMN join_opened_at TIMESTAMPTZ NOT NULL DEFAULT now(), ADD COLUMN join_closed_by VARCHAR(20);

-- 초대 링크로 들어온 가입 신청. 동아리와 회원마다 하나이고, 승인하면 부원이 되면서 지운다
CREATE TABLE club_join_request (
    id            UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    club_id       UUID        NOT NULL REFERENCES club (id) ON DELETE CASCADE,
    member_id     UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    status        VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    reject_reason VARCHAR(200),
    requested_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    handled_at    TIMESTAMPTZ,
    UNIQUE (club_id, member_id)
);
CREATE INDEX idx_club_join_request_member ON club_join_request (member_id);
