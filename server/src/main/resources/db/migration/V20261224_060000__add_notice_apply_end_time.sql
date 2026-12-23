-- 마감 시각(HH:mm). 분석한 마감일이 저장된 마감일과 같을 때만 믿고, 00:00은 그날 밤 자정일 수 있어 뺀다
ALTER TABLE notice ADD COLUMN apply_end_time VARCHAR(5);
UPDATE notice n SET apply_end_time = a.result #>> '{applyEnd,time}'
FROM notice_analysis a
WHERE a.notice_id = n.id
  AND a.result #>> '{applyEnd,date}' = to_char(n.apply_end, 'YYYY-MM-DD')
  AND a.result #>> '{applyEnd,time}' ~ '^(?!00:00)\d{2}:\d{2}$';
