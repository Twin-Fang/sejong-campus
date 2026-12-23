-- 접수일이 여러 번이면 시작일을 비우던 분석을 바로잡으려고, 아직 마감되지 않았는데 시작일이 없는 공지만 다시 분석하게 한다.
-- 다시 분석 대상이 아닌 공지의 해시를 비우면 관리자 검토에서 분석이 빠지므로 NoticeAnalysisRepository.findTargets와 같은 조건으로 좁힌다
UPDATE notice_analysis a SET content_hash = ''
FROM notice n
WHERE a.notice_id = n.id
  AND a.result->'applyStart'->>'date' IS NULL AND a.result->'applyEnd'->>'date' IS NOT NULL
  AND n.source_gone_at IS NULL
  AND n.apply_end >= CURRENT_DATE;
