-- 결제 기록은 탈퇴해도 남긴다
CREATE TABLE payment_order (
    id              UUID PRIMARY KEY,
    member_id       UUID         REFERENCES member (id) ON DELETE SET NULL,
    product         VARCHAR(20)  NOT NULL,
    -- 주문한 때의 가격과 크레딧. 상품을 바꿔도 달라지지 않는다
    amount          INTEGER      NOT NULL,
    credit          INTEGER      NOT NULL,
    status          VARCHAR(20)  NOT NULL,
    payment_key     VARCHAR(200),
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT now(),
    paid_at         TIMESTAMPTZ,
    refund_amount   INTEGER      NOT NULL DEFAULT 0,
    refund_credit   INTEGER      NOT NULL DEFAULT 0,
    -- 환불을 다시 시도할 때마다 바뀌고, 같은 시도를 다시 물을 때는 그대로다
    refund_key      UUID,
    refund_by       VARCHAR(255),
    refunded_at     TIMESTAMPTZ
);

CREATE INDEX idx_payment_order_member ON payment_order (member_id, created_at DESC);
CREATE INDEX idx_payment_order_paid ON payment_order (paid_at DESC) WHERE paid_at IS NOT NULL;
