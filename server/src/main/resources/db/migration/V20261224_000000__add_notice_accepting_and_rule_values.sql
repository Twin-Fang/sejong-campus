-- 규칙으로 읽은 값을 따로 두고, category·apply_start·apply_end에는 AI가 읽은 값까지 합쳐 정한 값을 둔다
ALTER TABLE notice
    ADD COLUMN accepting        BOOLEAN,
    ADD COLUMN rule_category    VARCHAR(50),
    ADD COLUMN rule_apply_start DATE,
    ADD COLUMN rule_apply_end   DATE;
UPDATE notice SET rule_category = category, rule_apply_start = apply_start, rule_apply_end = apply_end;
ALTER TABLE notice ALTER COLUMN rule_category SET NOT NULL;
-- 신청받는 글인지를 새로 읽도록 다시 분석하게 한다. 그동안은 지금 분석 결과를 그대로 쓴다
UPDATE notice_analysis SET content_hash = '';
