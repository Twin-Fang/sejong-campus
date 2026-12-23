-- 행사 시각은 글자 순서로 견주므로 0 없이 저장된 시각("T7:00")에 0을 채운다
UPDATE notice_analysis
SET result = jsonb_set(result, '{event,start}', to_jsonb(regexp_replace(result #>> '{event,start}', 'T(\d:)', 'T0\1')))
WHERE result #>> '{event,start}' ~ 'T\d:';

UPDATE notice_analysis
SET result = jsonb_set(result, '{event,end}', to_jsonb(regexp_replace(result #>> '{event,end}', 'T(\d:)', 'T0\1')))
WHERE result #>> '{event,end}' ~ 'T\d:';
