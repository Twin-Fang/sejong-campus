CREATE TABLE notice (
    id           UUID PRIMARY KEY,
    category     VARCHAR(50)  NOT NULL,
    article_no   VARCHAR(255) NOT NULL,
    title        TEXT         NOT NULL,
    content      TEXT         NOT NULL,
    department   VARCHAR(255) NOT NULL,
    published_at DATE         NOT NULL,
    url          TEXT         NOT NULL,
    attachments  JSONB        NOT NULL,
    created_at   TIMESTAMPTZ  NOT NULL,
    updated_at   TIMESTAMPTZ  NOT NULL,
    CONSTRAINT uk_notice_category_article_no UNIQUE (category, article_no)
);
