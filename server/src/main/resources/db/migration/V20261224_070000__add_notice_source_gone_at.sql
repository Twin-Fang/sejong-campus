-- 학교가 원문을 지운 것을 확인한 때. 원문이 있거나 확인하지 않았으면 NULL이다
ALTER TABLE notice ADD COLUMN source_gone_at TIMESTAMPTZ;
