-- 앱을 켤 때 창으로 띄우는 공지
CREATE TABLE popup_notice (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title      VARCHAR(40)  NOT NULL,
    body       VARCHAR(300) NOT NULL,
    url        VARCHAR(500),
    starts_at  TIMESTAMPTZ  NOT NULL,
    ends_at    TIMESTAMPTZ  NOT NULL,
    enabled    BOOLEAN      NOT NULL,
    created_by VARCHAR(255) NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now()
);
