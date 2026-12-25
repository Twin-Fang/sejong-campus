-- 배포하는 동안 이전 서버가 grade 없이 넣으므로 기본값을 둔다
ALTER TABLE club_manager ADD COLUMN grade VARCHAR(20) NOT NULL DEFAULT 'STAFF';
UPDATE club_manager SET grade = 'VICE_PRESIDENT' WHERE role LIKE '%회장%';
-- 동아리마다 가장 먼저 된 회장 한 명, 회장이 없으면 가장 먼저 된 운영진이 회장이다
UPDATE club_manager SET grade = 'PRESIDENT' WHERE id IN (
    SELECT DISTINCT ON (club_id) id FROM club_manager
    ORDER BY club_id, (role LIKE '%회장%' AND role NOT LIKE '%부회장%') DESC, created_at, id);
CREATE UNIQUE INDEX uq_club_manager_president ON club_manager (club_id) WHERE grade = 'PRESIDENT';

-- invite_code가 비어 있으면 초대 링크가 꺼져 있다. roster_asked_on은 명부 확인을 마지막으로 부탁한 날이다
ALTER TABLE club ADD COLUMN invite_code VARCHAR(8) UNIQUE, ADD COLUMN roster_asked_on DATE;

-- 명부는 회원 정보로 그때그때 만들고, 고친 값과 본인 확인만 둔다. track(계열)이 비어 있으면 고치지 않은 줄이다
CREATE TABLE club_roster_entry (
    club_id      UUID NOT NULL REFERENCES club (id) ON DELETE CASCADE,
    member_id    UUID NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    track        VARCHAR(50),
    department   VARCHAR(50),
    confirmed_at TIMESTAMPTZ,
    correction   VARCHAR(200),
    PRIMARY KEY (club_id, member_id)
);
CREATE INDEX idx_club_roster_entry_member ON club_roster_entry (member_id);
