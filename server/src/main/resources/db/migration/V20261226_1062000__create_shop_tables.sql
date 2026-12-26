-- 학교 주변의 가게, 등록 요청, 제휴, 학생의 한 줄 평.
-- 카카오가 준 이름, 주소, 좌표, 전화번호, 분류는 어느 칸에도 넣지 않는다. 화면이 query로 다시 찾아 place_id가 같은 결과를 보인다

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
    -- 카카오맵의 장소 ID
    place_id      VARCHAR(15) NOT NULL UNIQUE,
    -- 학생이나 운영자, 관리자가 검색창에 직접 친 검색어
    query         VARCHAR(60) NOT NULL,
    -- 종류와 구역은 사람이 고른다
    kind          VARCHAR(10) NOT NULL,
    area_id       UUID        REFERENCES shop_area (id),
    -- 돈을 받고 올린 가게
    ad            BOOLEAN     NOT NULL DEFAULT FALSE,
    -- 추천 맛집으로 등록한 때. 비어 있으면 제휴만 하거나, 추천받는 중이거나, 추천을 채우지 못한 가게다
    listed_at     TIMESTAMPTZ,
    hidden_reason VARCHAR(200),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_shop_area ON shop (area_id);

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

-- 추천 맛집으로 등록해 달라는 요청. expires_at 전에 다른 학생의 추천을 정한 수만큼 받으면 등록한다. 한 가게에 열린 요청은 하나다(가게의 줄을 잠그고 확인한다)
CREATE TABLE shop_request (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    shop_id       UUID        NOT NULL REFERENCES shop (id),
    member_id     UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    -- 요청하면서 쓴 한 줄 평
    review_id     UUID        NOT NULL REFERENCES shop_review (id) ON DELETE CASCADE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    expires_at    TIMESTAMPTZ NOT NULL,
    registered_at TIMESTAMPTZ,
    -- 학생이 그만뒀거나 관리자가 내린 때. 관리자가 내렸으면 까닭이 있다
    closed_at     TIMESTAMPTZ,
    closed_reason VARCHAR(200)
);
CREATE INDEX idx_shop_request_shop ON shop_request (shop_id, created_at DESC);
CREATE INDEX idx_shop_request_member ON shop_request (member_id, created_at DESC);
CREATE INDEX idx_shop_request_review ON shop_request (review_id);
CREATE INDEX idx_shop_request_open ON shop_request (expires_at) WHERE registered_at IS NULL AND closed_at IS NULL;

CREATE TABLE shop_request_vote (
    request_id UUID        NOT NULL REFERENCES shop_request (id) ON DELETE CASCADE,
    member_id  UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (request_id, member_id)
);
CREATE INDEX idx_shop_request_vote_member ON shop_request_vote (member_id, created_at DESC);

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
