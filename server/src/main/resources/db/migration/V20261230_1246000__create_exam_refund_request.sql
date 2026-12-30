-- 산 학생이 낸 환불 요청. 거절되면 다시 요청할 수 없게 구매 하나에 한 줄만 둔다
CREATE TABLE exam_refund_request (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    purchase_id UUID        NOT NULL UNIQUE REFERENCES exam_purchase (id) ON DELETE CASCADE,
    reason      VARCHAR(20) NOT NULL,
    -- 직접 적은 이유
    detail      VARCHAR(200),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    handled_at  TIMESTAMPTZ,
    handled_by  VARCHAR(255),
    approved    BOOLEAN
);
CREATE INDEX idx_exam_refund_request_open ON exam_refund_request (created_at) WHERE handled_at IS NULL;

-- 판매자가 이미 써서 회수하지 못한 크레딧. 다음 판매 크레딧에서 뺀다. 탈퇴하고 다시 가입해도 이어진다. 학번은 알아볼 수 없게 바꾼 값이다
CREATE TABLE exam_seller_debt (
    student_hash VARCHAR(64) PRIMARY KEY,
    amount       INTEGER NOT NULL CHECK (amount >= 0)
);
