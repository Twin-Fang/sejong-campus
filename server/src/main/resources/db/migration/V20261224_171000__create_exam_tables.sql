CREATE TABLE exam_material (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    -- 탈퇴해도 이미 산 학생은 받을 수 있게 남긴다
    seller_id     UUID         REFERENCES member (id) ON DELETE SET NULL,
    kind          VARCHAR(20)  NOT NULL,
    course_number VARCHAR(20)  NOT NULL,
    course_name   VARCHAR(100) NOT NULL,
    instructor    VARCHAR(50)  NOT NULL,
    term_name     VARCHAR(30)  NOT NULL,
    description   VARCHAR(500) NOT NULL,
    -- 첫 장을 알아볼 수 없게 줄인 그림. 만들지 못했으면 비어 있다
    preview       BYTEA,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    -- 판매자가 판매를 멈춘 때
    stopped_at    TIMESTAMPTZ,
    -- 신고나 삭제 요청으로 숨긴 때와 삭제를 확정한 때
    hidden_at     TIMESTAMPTZ,
    removed_at    TIMESTAMPTZ,
    handled_by    VARCHAR(255)
);

CREATE INDEX idx_exam_material_created ON exam_material (created_at DESC);
CREATE INDEX idx_exam_material_seller ON exam_material (seller_id);

CREATE TABLE exam_purchase (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    material_id    UUID        NOT NULL REFERENCES exam_material (id) ON DELETE CASCADE,
    buyer_id       UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    -- 환불할 때 쓰는 구매 당시 금액
    paid_amount    INTEGER     NOT NULL,
    earned_amount  INTEGER     NOT NULL,
    seller_amount  INTEGER     NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    refunded_at    TIMESTAMPTZ
);

CREATE UNIQUE INDEX uk_exam_purchase ON exam_purchase (material_id, buyer_id) WHERE refunded_at IS NULL;
CREATE INDEX idx_exam_purchase_buyer ON exam_purchase (buyer_id);

CREATE TABLE exam_like (
    material_id UUID NOT NULL REFERENCES exam_material (id) ON DELETE CASCADE,
    member_id   UUID NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    PRIMARY KEY (material_id, member_id)
);

CREATE TABLE exam_report (
    material_id UUID         NOT NULL REFERENCES exam_material (id) ON DELETE CASCADE,
    member_id   UUID         NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    reason      VARCHAR(200) NOT NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    handled_at  TIMESTAMPTZ,
    PRIMARY KEY (material_id, member_id)
);

CREATE TABLE exam_takedown_request (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    material_id UUID         NOT NULL REFERENCES exam_material (id) ON DELETE CASCADE,
    name        VARCHAR(50)  NOT NULL,
    email       VARCHAR(100) NOT NULL,
    reason      VARCHAR(500) NOT NULL,
    -- 한 곳에서 자료를 마구 숨기지 못하게 하루 요청 수를 셀 때 쓴다
    address     VARCHAR(100) NOT NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    handled_at  TIMESTAMPTZ
);

CREATE INDEX idx_exam_takedown_material ON exam_takedown_request (material_id);
CREATE INDEX idx_exam_takedown_address ON exam_takedown_request (address, created_at);
