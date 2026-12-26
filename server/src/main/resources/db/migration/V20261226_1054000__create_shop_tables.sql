-- 학교 주변의 가게, 제휴, 학생의 한 줄 평. 가게는 공공데이터에서 가져오고, 없으면 학생과 단체와 관리자가 이름과 있는 곳을 적어 넣는다.

-- 화양리, 건대, 군자처럼 가게를 나누는 구역. 관리자가 더하고 고친다
CREATE TABLE shop_area (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name       VARCHAR(20) NOT NULL UNIQUE,
    sort_order INT         NOT NULL,
    hidden     BOOLEAN     NOT NULL DEFAULT FALSE
);
INSERT INTO shop_area (name, sort_order) VALUES ('화양리', 1), ('건대', 2), ('군자', 3);

CREATE TABLE shop (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    -- 공공데이터의 상가업소번호. 직접 넣은 가게는 비어 있다
    source_id     VARCHAR(30) UNIQUE,
    name          VARCHAR(60)  NOT NULL,
    kind          VARCHAR(10)  NOT NULL,
    area_id       UUID         REFERENCES shop_area (id),
    address       VARCHAR(120) NOT NULL,
    -- 공공데이터에서 온 위치만 있다. 지도에서 찍은 위치는 받지 않는다
    latitude      DOUBLE PRECISION,
    longitude     DOUBLE PRECISION,
    -- 두 시각이 같으면 24시간이고, 닫는 시각이 더 이르면 다음 날에 닫는다
    opens_at      TIME,
    closes_at     TIME,
    -- 돈을 받고 올린 가게
    ad            BOOLEAN      NOT NULL DEFAULT FALSE,
    -- 사람이 고친 가게는 새 공공데이터로 덮어쓰지 않는다
    edited        BOOLEAN      NOT NULL DEFAULT FALSE,
    -- 새 공공데이터에서 빠진 때
    closed_at     TIMESTAMPTZ,
    hidden_reason VARCHAR(200),
    -- 같은 가게와 합치면 남긴 가게를 가리킨다. 새 공공데이터가 다시 만들지 않게 줄은 남긴다
    merged_into   UUID         REFERENCES shop (id),
    -- 목록에 없던 가게를 넣은 학생. 관리자만 본다
    created_by    UUID         REFERENCES member (id) ON DELETE SET NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CHECK ((latitude IS NULL) = (longitude IS NULL)),
    CHECK ((opens_at IS NULL) = (closes_at IS NULL))
);
CREATE INDEX idx_shop_area ON shop (area_id);
CREATE INDEX idx_shop_created_by ON shop (created_by) WHERE created_by IS NOT NULL;
CREATE INDEX idx_shop_merged_into ON shop (merged_into) WHERE merged_into IS NOT NULL;

-- 공식 계정이 매장과 맺은 제휴. account_id는 club이나 entry_group의 id다. 학교 주변 매장이 아니면(공연, 어학 등) shop_id 없이 name만 적는다.
-- ends_on이 지났거나 ended_at이 있으면 끝난 제휴다. 사진은 stored_file(purpose SHOP_DEAL_IMAGE)에 있다
CREATE TABLE shop_deal (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id    UUID         NOT NULL,
    shop_id       UUID         REFERENCES shop (id),
    name          VARCHAR(60),
    benefit       VARCHAR(40)  NOT NULL,
    terms         VARCHAR(100) NOT NULL DEFAULT '',
    ends_on       DATE,
    ended_at      TIMESTAMPTZ,
    hidden_reason VARCHAR(200),
    -- 실제로 올린 학생. 같은 단체를 맡은 학생과 관리자만 보고, 관리자가 올렸으면 비어 있다
    posted_by     UUID         REFERENCES member (id) ON DELETE SET NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CHECK (num_nonnulls(shop_id, name) = 1)
);
CREATE INDEX idx_shop_deal_account ON shop_deal (account_id);
CREATE INDEX idx_shop_deal_shop ON shop_deal (shop_id);
CREATE INDEX idx_shop_deal_posted_by ON shop_deal (posted_by);

-- 학생의 추천. 탈퇴하면 함께 지운다. 사진은 stored_file(purpose SHOP_REVIEW_IMAGE)에 있다
CREATE TABLE shop_review (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    shop_id        UUID        NOT NULL REFERENCES shop (id),
    member_id      UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    author_display VARCHAR(20) NOT NULL,
    content        VARCHAR(60) NOT NULL,
    menu           VARCHAR(20) NOT NULL DEFAULT '',
    moods          TEXT[]      NOT NULL DEFAULT '{}',
    hidden_reason  VARCHAR(200),
    -- 학생이 지운 때. 관리자만 볼 수 있다
    deleted_at     TIMESTAMPTZ,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_shop_review_shop ON shop_review (shop_id, created_at DESC);
CREATE INDEX idx_shop_review_member ON shop_review (member_id, created_at DESC);

-- 또 갈래요
CREATE TABLE shop_again (
    shop_id    UUID        NOT NULL REFERENCES shop (id),
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (shop_id, member_id)
);
CREATE INDEX idx_shop_again_member ON shop_again (member_id);

CREATE TABLE shop_save (
    shop_id    UUID        NOT NULL REFERENCES shop (id),
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (shop_id, member_id)
);
CREATE INDEX idx_shop_save_member ON shop_save (member_id, created_at DESC);

-- 가게 정보나 한 줄 평의 신고. 신고한 학생이 탈퇴해도 남긴다
CREATE TABLE shop_report (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    shop_id    UUID         REFERENCES shop (id),
    review_id  UUID         REFERENCES shop_review (id) ON DELETE CASCADE,
    member_id  UUID         REFERENCES member (id) ON DELETE SET NULL,
    reason     VARCHAR(20)  NOT NULL,
    detail     VARCHAR(200) NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    handled_at TIMESTAMPTZ,
    handled_by VARCHAR(255),
    CHECK (num_nonnulls(shop_id, review_id) = 1)
);
CREATE UNIQUE INDEX uq_shop_report_shop_open ON shop_report (shop_id, member_id) WHERE handled_at IS NULL;
CREATE UNIQUE INDEX uq_shop_report_review_open ON shop_report (review_id, member_id) WHERE handled_at IS NULL;
CREATE INDEX idx_shop_report_member ON shop_report (member_id);
