ALTER TABLE notice RENAME COLUMN category TO source;
ALTER TABLE notice RENAME CONSTRAINT uk_notice_category_article_no TO uk_notice_source_article_no;
ALTER TABLE notice
    ADD COLUMN category    VARCHAR(50) NOT NULL DEFAULT 'GENERAL',
    ADD COLUMN apply_start DATE,
    ADD COLUMN apply_end   DATE;
CREATE INDEX idx_notice_category ON notice (category);
