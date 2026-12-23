-- 졸업하거나 탈퇴해도 팀의 서비스 소개는 남도록 신청한 회원만 비운다
CREATE TABLE showcase (
    id               UUID PRIMARY KEY,
    member_id        UUID         REFERENCES member (id) ON DELETE SET NULL,
    name             VARCHAR(30)  NOT NULL,
    summary          VARCHAR(60)  NOT NULL,
    description      VARCHAR(2000) NOT NULL,
    category         VARCHAR(20)  NOT NULL,
    maker            VARCHAR(30)  NOT NULL,
    web_url          VARCHAR(500),
    app_url          VARCHAR(500),
    color            VARCHAR(7)   NOT NULL,
    status           VARCHAR(20)  NOT NULL,
    reject_reason    VARCHAR(200),
    handled_at       TIMESTAMPTZ,
    handled_by       VARCHAR(255),
    version          BIGINT       NOT NULL DEFAULT 0,
    created_at       TIMESTAMPTZ  NOT NULL,
    updated_at       TIMESTAMPTZ  NOT NULL
);
CREATE INDEX idx_showcase_status ON showcase (status, created_at DESC);
CREATE INDEX idx_showcase_member ON showcase (member_id);

-- 끝난 광고도 노출과 클릭 수를 볼 수 있게 남긴다
CREATE TABLE showcase_ad (
    id               UUID PRIMARY KEY,
    showcase_id      UUID         NOT NULL REFERENCES showcase (id) ON DELETE CASCADE,
    starts_on        DATE         NOT NULL,
    ends_on          DATE         NOT NULL,
    impression_count BIGINT       NOT NULL DEFAULT 0,
    click_count      BIGINT       NOT NULL DEFAULT 0,
    created_by       VARCHAR(255) NOT NULL,
    created_at       TIMESTAMPTZ  NOT NULL,
    updated_at       TIMESTAMPTZ  NOT NULL,
    CHECK (ends_on >= starts_on)
);
CREATE INDEX idx_showcase_ad_showcase ON showcase_ad (showcase_id);

-- 만든 팀의 동의를 받은 뒤 관리자가 승인하면 공개된다
INSERT INTO showcase (id, name, summary, description, category, maker, web_url, color, status, created_at, updated_at) VALUES
    (gen_random_uuid(), '올클', '여석 알림부터 수강신청 연습까지 한 번에 해요',
     '시간표 관리, 과목 분석, 수강신청 연습, 실시간 여석 알림, 졸업요건 검사를 할 수 있어요.',
     'COURSE', 'ALLCLL', 'https://allcll.kr', '#007AFF', 'PENDING', now(), now());
