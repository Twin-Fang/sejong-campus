-- 공부하는 동안 앱을 나간 때. 10초 안에 돌아오면 비우고, 넘으면 이때 끝난다. 이 기능이 없는 앱의 기록은 늘 비어 있다
ALTER TABLE study_session ADD COLUMN left_at TIMESTAMPTZ;
-- 마지막으로 받은 나감의 번호(앱이 나간 때의 밀리초). 늦게 오거나 두 번 온 요청을 가려낸다
ALTER TABLE study_session ADD COLUMN leave_no BIGINT;
-- 끝난 까닭: STOP(직접 끝냄), LIMIT(답이 없음), LEFT(앱을 나감), ADMIN(관리자)
ALTER TABLE study_session ADD COLUMN end_reason VARCHAR(10);
UPDATE study_session SET end_reason = CASE WHEN ended_at >= confirmed_at + INTERVAL '3 hours' THEN 'LIMIT' ELSE 'STOP' END WHERE ended_at IS NOT NULL;
