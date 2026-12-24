CREATE TABLE club (
    id          UUID PRIMARY KEY,
    name        VARCHAR(30)  NOT NULL UNIQUE,
    division    VARCHAR(20)  NOT NULL,
    kind        VARCHAR(20)  NOT NULL,
    activity    VARCHAR(30)  NOT NULL,
    room        VARCHAR(30),
    summary     VARCHAR(60),
    description VARCHAR(2000),
    meeting     VARCHAR(60),
    fee         VARCHAR(60),
    channel_url VARCHAR(500),
    source_url  VARCHAR(500),
    checked_on  DATE,
    created_at  TIMESTAMPTZ  NOT NULL,
    updated_at  TIMESTAMPTZ  NOT NULL
);

-- 모집 글과 소식. 쓴 운영진이 탈퇴해도 글은 남긴다
CREATE TABLE club_post (
    id           UUID PRIMARY KEY,
    club_id      UUID          NOT NULL REFERENCES club (id) ON DELETE CASCADE,
    member_id    UUID          REFERENCES member (id) ON DELETE SET NULL,
    type         VARCHAR(20)   NOT NULL,
    title        VARCHAR(60)   NOT NULL,
    content      VARCHAR(3000) NOT NULL,
    starts_on    DATE,
    ends_on      DATE,
    target       VARCHAR(100),
    apply_method VARCHAR(300),
    link_url     VARCHAR(500),
    hidden_at    TIMESTAMPTZ,
    hidden_by    VARCHAR(255),
    created_at   TIMESTAMPTZ   NOT NULL,
    updated_at   TIMESTAMPTZ   NOT NULL,
    CHECK (ends_on >= starts_on),
    CHECK (type <> 'RECRUIT' OR starts_on IS NOT NULL)
);
CREATE INDEX idx_club_post_club ON club_post (club_id, created_at DESC);

CREATE TABLE club_manager (
    id         UUID PRIMARY KEY     DEFAULT gen_random_uuid(),
    club_id    UUID        NOT NULL REFERENCES club (id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    role       VARCHAR(20) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (club_id, member_id)
);
CREATE INDEX idx_club_manager_member ON club_manager (member_id);

CREATE TABLE club_application (
    id            UUID PRIMARY KEY,
    club_id       UUID         NOT NULL REFERENCES club (id) ON DELETE CASCADE,
    member_id     UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    role          VARCHAR(20)  NOT NULL,
    evidence      VARCHAR(500) NOT NULL,
    status        VARCHAR(20)  NOT NULL,
    reject_reason VARCHAR(200),
    handled_at    TIMESTAMPTZ,
    handled_by    VARCHAR(255),
    created_at    TIMESTAMPTZ  NOT NULL,
    updated_at    TIMESTAMPTZ  NOT NULL
);
CREATE UNIQUE INDEX uq_club_application_pending ON club_application (club_id, member_id) WHERE status = 'PENDING';
CREATE INDEX idx_club_application_member ON club_application (member_id);

CREATE TABLE saved_club (
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    club_id    UUID        NOT NULL REFERENCES club (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (member_id, club_id)
);
CREATE INDEX idx_saved_club_club ON saved_club (club_id);

-- 다른 운영진이 이 회원에게 동아리를 넘길 때 적는 코드
CREATE TABLE club_transfer_code (
    member_id UUID PRIMARY KEY REFERENCES member (id) ON DELETE CASCADE,
    code      VARCHAR(8) NOT NULL UNIQUE
);

-- 학교 공식 페이지의 중앙동아리 44곳. 2026-12-24에 확인했다
INSERT INTO club (id, name, division, kind, activity, room, source_url, checked_on, created_at, updated_at)
SELECT gen_random_uuid(), name, division, 'CENTRAL', activity, room, 'https://www.sejong.ac.kr/kor/unilife/clubs.do', DATE '2026-12-24', now(), now()
FROM (VALUES
    ('늘혬코러스', 'PERFORMANCE', '밴드', '학생회관 510호'),
    ('더블랙', 'PERFORMANCE', '음악', '학생회관 620호'),
    ('사운드플러스', 'PERFORMANCE', '음악', '학생회관 505호'),
    ('세종극회', 'PERFORMANCE', '연극', '학생회관 526호'),
    ('소울트레인', 'PERFORMANCE', '음악', '학생회관 B201호'),
    ('인트로', 'PERFORMANCE', '댄스', '학생회관 B202호'),
    ('터벌림', 'PERFORMANCE', '풍물', '학생회관 621호'),
    ('페이지 세븐', 'PERFORMANCE', '음악', '학생회관 605호'),
    ('한울림', 'PERFORMANCE', '클래식 기타', '학생회관 514호'),
    ('두바퀴', 'CULTURE', '바이크', '학생회관 624호'),
    ('마스터', 'CULTURE', '보드게임', '학생회관 603호'),
    ('밤부', 'CULTURE', '사진', '학생회관 507호'),
    ('유스호스텔', 'CULTURE', '여행', '학생회관 509호'),
    ('한손', 'CULTURE', '만화', '학생회관 522호'),
    ('TODO', 'CULTURE', '체험·탐방', '학생회관 601호'),
    ('SELS', 'VOLUNTEER', '영어교육봉사', '학생회관 504호'),
    ('죽순회', 'VOLUNTEER', '봉사', '학생회관 532호'),
    ('레지나', 'RELIGION', '가톨릭', '학생회관 520호'),
    ('CCC', 'RELIGION', '선교', '학생회관 623호'),
    ('IVF', 'RELIGION', '기독학생회', '학생회관 523호'),
    ('JYM', 'RELIGION', '선교', '학생회관 517호'),
    ('발파람', 'SPORTS', '택견', '학생회관 503호'),
    ('세종킹스', 'SPORTS', '야구', '학생회관 519호'),
    ('요트부', 'SPORTS', '요트', '학생회관 528호'),
    ('점프', 'SPORTS', '스노우보드', '학생회관 604호'),
    ('RUSH', 'SPORTS', '농구', '학생회관 516호'),
    ('STC', 'SPORTS', '테니스', '학생회관 508호'),
    ('TSP', 'SPORTS', '탁구', '학생회관 511호'),
    ('산악부', 'SPORTS', '등산', '학생회관 502호'),
    ('세종스키', 'SPORTS', '스키', '학생회관 506호'),
    ('이스케이퍼', 'SPORTS', '주짓수', '학생회관 515호'),
    ('FC 해례본', 'SPORTS', '축구', '학생회관 501호'),
    ('세콕세콕', 'SPORTS', '배드민턴', '학생회관 525호'),
    ('롤링세종', 'SPORTS', '볼링', '학생회관 529호'),
    ('별무리', 'ACADEMIC', '천문', '학생회관 524호'),
    ('세종문학회', 'ACADEMIC', '문학', '학생회관 607호'),
    ('세종서회', 'ACADEMIC', '서예', '학생회관 512호'),
    ('유마프랜', 'ACADEMIC', '마케팅', '학생회관 606호'),
    ('인터페이스', 'ACADEMIC', '프로그래밍', '학생회관 518호'),
    ('UNSA', 'ACADEMIC', '국제', '학생회관 521호'),
    ('아롬', 'ACADEMIC', '앱 개발', '학생회관 622호'),
    ('SAI', 'ACADEMIC', '인공지능', '학생회관 513호'),
    ('엔샵', 'ACADEMIC', '프로그래밍', '학생회관 530호'),
    ('세종투자연구회', 'ACADEMIC', '금융투자', '학생회관 531호')
) AS school (name, division, activity, room);
