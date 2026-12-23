-- 관리자가 가린 프로필은 본인이 공개해도 다른 학생에게 보이지 않는다
ALTER TABLE member ADD COLUMN profile_hidden BOOLEAN NOT NULL DEFAULT FALSE;

-- 신고한 학생이 탈퇴해도 신고는 남긴다
CREATE TABLE profile_report (
    id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reported_member_id UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    member_id          UUID         REFERENCES member (id) ON DELETE SET NULL,
    reason             VARCHAR(20)  NOT NULL,
    detail             VARCHAR(200) NOT NULL DEFAULT '',
    created_at         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    handled_at         TIMESTAMPTZ,
    handled_by         VARCHAR(255),
    UNIQUE (reported_member_id, member_id)
);
