-- 세종캠퍼스가 여는 경품 이벤트. 학생회와 동아리의 행사 신청(entry_event)과 다르고, 크레딧을 주는 이벤트는 mission_event에 있다.
-- RAFFLE은 announce_at에 서버가 뽑고, FIRST_COME은 starts_at부터 누른 순서로 준다.
-- applicant_count는 추첨이면 뽑을 때 있던 응모자 수, 선착순이면 누른 학생 수다
CREATE TABLE promotion (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    kind            VARCHAR(20)  NOT NULL CHECK (kind IN ('RAFFLE', 'FIRST_COME')),
    title           VARCHAR(40)  NOT NULL,
    description     VARCHAR(300) NOT NULL,
    condition       VARCHAR(20)  NOT NULL,
    starts_at       TIMESTAMPTZ  NOT NULL,
    ends_at         TIMESTAMPTZ  NOT NULL,
    announce_at     TIMESTAMPTZ,
    claim_by        TIMESTAMPTZ  NOT NULL,
    stopped_at      TIMESTAMPTZ,
    drawn_at        TIMESTAMPTZ,
    sold_out_at     TIMESTAMPTZ,
    applicant_count INT          NOT NULL DEFAULT 0,
    created_by      VARCHAR(255) NOT NULL,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CHECK (ends_at > starts_at),
    CHECK ((kind = 'RAFFLE') = (announce_at IS NOT NULL)),
    CHECK (announce_at >= ends_at)
);
CREATE INDEX idx_promotion_ends_at ON promotion (ends_at);

-- use_place와 use_until은 기프티콘을 쓸 수 있는 곳과 마지막 날이다
CREATE TABLE promotion_prize (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    promotion_id UUID        NOT NULL REFERENCES promotion (id),
    sort_order   INT         NOT NULL,
    name         VARCHAR(40) NOT NULL,
    quantity     INT         NOT NULL CHECK (quantity > 0),
    price        INT         NOT NULL CHECK (price >= 0),
    delivery     VARCHAR(20) NOT NULL CHECK (delivery IN ('GIFTICON', 'SHIPPING')),
    use_place    VARCHAR(100),
    use_until    DATE
);
CREATE INDEX idx_promotion_prize_promotion ON promotion_prize (promotion_id, sort_order);

-- 번호는 암호화해서 두고 관리자에게는 last_four만 보인다. 번호가 비어 있으면 이미지다(stored_file의 GIFTICON_IMAGE, 공개하지 않는 폴더)
CREATE TABLE promotion_gifticon (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    prize_id       UUID        NOT NULL REFERENCES promotion_prize (id),
    code_encrypted TEXT,
    last_four      VARCHAR(4),
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    erased_at      TIMESTAMPTZ
);
CREATE INDEX idx_promotion_gifticon_prize ON promotion_gifticon (prize_id);

CREATE TABLE promotion_entry (
    promotion_id UUID        NOT NULL REFERENCES promotion (id),
    member_id    UUID        NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    applied_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (promotion_id, member_id)
);
CREATE INDEX idx_promotion_entry_member ON promotion_entry (member_id);

-- 추첨에 뽑혔거나 선착순으로 받은 학생. 취소한 줄도 남겨서 같은 학생을 다시 뽑지 않는다. number는 뽑거나 누른 순서다.
-- 탈퇴하거나 오래되면 member_id만 지워서 몇 명이 받았는지는 남긴다
CREATE TABLE promotion_winner (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    promotion_id UUID        NOT NULL REFERENCES promotion (id),
    prize_id     UUID        NOT NULL REFERENCES promotion_prize (id),
    member_id    UUID        REFERENCES member (id) ON DELETE SET NULL,
    number       INT         NOT NULL,
    gifticon_id  UUID        UNIQUE REFERENCES promotion_gifticon (id),
    claim_by     TIMESTAMPTZ NOT NULL,
    won_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    claimed_at   TIMESTAMPTZ,
    used_at      TIMESTAMPTZ,
    sent_at      TIMESTAMPTZ,
    canceled_at  TIMESTAMPTZ,
    UNIQUE (promotion_id, member_id),
    UNIQUE (promotion_id, number)
);
CREATE INDEX idx_promotion_winner_member ON promotion_winner (member_id);
CREATE INDEX idx_promotion_winner_prize ON promotion_winner (prize_id);

-- 실물 경품을 보낼 곳. 보냈다고 표시하거나 탈퇴하면 줄을 지운다
CREATE TABLE promotion_receiver (
    winner_id UUID PRIMARY KEY REFERENCES promotion_winner (id) ON DELETE CASCADE,
    member_id UUID NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    encrypted TEXT NOT NULL
);
CREATE INDEX idx_promotion_receiver_member ON promotion_receiver (member_id);

-- 뽑은 기록. reason이 있으면 다시 뽑은 것이고, 경품과 까닭은 학생에게도 보인다. 고치거나 지울 수 없다
CREATE TABLE promotion_draw (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    promotion_id    UUID         NOT NULL REFERENCES promotion (id),
    prize_name      VARCHAR(40),
    winner_count    INT          NOT NULL,
    candidate_count INT          NOT NULL,
    reason          VARCHAR(100),
    admin_name      VARCHAR(255),
    drawn_at        TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX idx_promotion_draw_promotion ON promotion_draw (promotion_id);

CREATE FUNCTION reject_promotion_draw_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'promotion_draw is append-only';
END $$;
CREATE TRIGGER promotion_draw_append_only BEFORE UPDATE OR DELETE ON promotion_draw
    FOR EACH ROW EXECUTE FUNCTION reject_promotion_draw_change();

-- 열리기 전에 알려 달라고 한 학생. event_id는 promotion이나 mission_event의 id다. 알리면 지운다
CREATE TABLE promotion_alarm (
    event_id  UUID NOT NULL,
    member_id UUID NOT NULL REFERENCES member (id) ON DELETE CASCADE,
    PRIMARY KEY (event_id, member_id)
);
CREATE INDEX idx_promotion_alarm_member ON promotion_alarm (member_id);
