-- 홈과 이벤트 페이지에 거는 우리 배너. 날짜는 한국 날짜이고 끝나는 날까지 보인다.
-- 몇 번 보이고 눌렸는지만 세고 누가 봤는지는 남기지 않는다. 그림을 올렸으면 stored_file의 BANNER_IMAGE를 art 대신 보인다
CREATE TABLE banner (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    small_text       VARCHAR(14)   NOT NULL,
    title            VARCHAR(28)   NOT NULL,
    art              VARCHAR(20)   NOT NULL,
    url              VARCHAR(500)  NOT NULL,
    places           VARCHAR(20)[] NOT NULL CHECK (cardinality(places) > 0),
    starts_on        DATE          NOT NULL,
    ends_on          DATE          NOT NULL,
    taken_down_at    TIMESTAMPTZ,
    impression_count BIGINT        NOT NULL DEFAULT 0,
    click_count      BIGINT        NOT NULL DEFAULT 0,
    created_by       VARCHAR(255)  NOT NULL,
    created_at       TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CHECK (ends_on >= starts_on)
);
CREATE INDEX idx_banner_ends_on ON banner (ends_on) WHERE taken_down_at IS NULL;
