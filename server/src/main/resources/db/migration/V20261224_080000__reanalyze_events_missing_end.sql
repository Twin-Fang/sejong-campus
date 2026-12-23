-- 끝 시각이 빠진 행사만 다시 분석하게 한다. 다시 분석 대상이 아닌 공지의 해시를 비우면
-- 관리자 검토에서 분석이 빠지므로 NoticeAnalysisRepository.findTargets와 같은 조건으로 좁힌다
UPDATE notice_analysis a SET content_hash = ''
FROM notice n
WHERE a.notice_id = n.id
  AND a.result->'event'->>'timeKnown' = 'true' AND a.result->'event'->>'end' IS NULL
  AND n.source_gone_at IS NULL
  AND (n.apply_end >= CURRENT_DATE OR (n.apply_end IS NULL AND n.published_at >= CURRENT_DATE - 30));
