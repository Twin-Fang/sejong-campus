-- 두드림이 준 평균은 서로 맞지 않아 쓰지 않는다. 본인 점수만 남긴다
UPDATE member
SET competency = jsonb_build_object('scores', (
    SELECT jsonb_agg(jsonb_build_object('name', score -> 'name', 'mine', score -> 'mine') ORDER BY position)
    FROM jsonb_array_elements(competency -> 'scores') WITH ORDINALITY AS item(score, position)))
WHERE competency IS NOT NULL;
