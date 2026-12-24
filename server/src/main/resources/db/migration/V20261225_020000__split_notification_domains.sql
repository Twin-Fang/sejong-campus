-- 학생이 바꾼 도메인과 종류. 배포하는 동안 이전 서버가 options를 함께 쓰므로 options는 그대로 두고 다음 배포에서 지운다
ALTER TABLE notification_setting
    ADD COLUMN domains       JSONB   NOT NULL DEFAULT '{}',
    ADD COLUMN kinds         JSONB   NOT NULL DEFAULT '{}',
    -- 소리 없이 받는 시간. 끝이 시작보다 이르면 다음 날이다
    ADD COLUMN quiet_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN quiet_start   TIME    NOT NULL DEFAULT '22:00',
    ADD COLUMN quiet_end     TIME    NOT NULL DEFAULT '08:00';

-- 꺼 두거나 켠 것을 나눈 종류에 그대로 옮긴다
UPDATE notification_setting SET kinds = (options - 'EXTERNAL_RECOMMENDATION' - 'CLUB_RECRUIT')
    || CASE WHEN options ? 'EXTERNAL_RECOMMENDATION' THEN jsonb_build_object(
        'EXTERNAL_CONTEST', options -> 'EXTERNAL_RECOMMENDATION', 'EXTERNAL_ACTIVITY', options -> 'EXTERNAL_RECOMMENDATION') ELSE '{}' END
    || CASE WHEN options ? 'CLUB_RECRUIT' THEN jsonb_build_object(
        'CLUB_RECRUIT_START', options -> 'CLUB_RECRUIT', 'CLUB_RECRUIT_3_DAYS', options -> 'CLUB_RECRUIT',
        'CLUB_RECRUIT_TODAY', options -> 'CLUB_RECRUIT') ELSE '{}' END
WHERE options <> '{}';

-- 이전 서버가 읽을 수 있게 type은 남기고, 새 서버는 domain만 쓴다. type은 다음 배포에서 지운다
ALTER TABLE notification
    ALTER COLUMN type SET DEFAULT 'SERVICE',
    ADD COLUMN domain        VARCHAR(30)  NOT NULL DEFAULT 'SERVICE',
    -- 눌렀을 때 열 화면. 비어 있으면 알림 상세를 연다
    ADD COLUMN path          VARCHAR(300),
    ADD COLUMN push_status   VARCHAR(20)  NOT NULL DEFAULT 'UNKNOWN',
    ADD COLUMN push_attempts INTEGER      NOT NULL DEFAULT 0,
    ADD COLUMN pushed_at     TIMESTAMPTZ,
    -- 푸시를 받은 기기 수
    ADD COLUMN delivered     INTEGER      NOT NULL DEFAULT 0;
UPDATE notification SET domain = CASE type
    WHEN 'DEADLINE' THEN 'SAVED_NOTICE' WHEN 'DEADLINE_CHANGED' THEN 'SAVED_NOTICE' WHEN 'NEW_NOTICE' THEN 'NEW_NOTICE'
    WHEN 'EXTERNAL_RECOMMENDATION' THEN 'ACTIVITY' WHEN 'UPCOMING_NOTICE' THEN 'ACADEMIC' WHEN 'CLUB_RECRUIT' THEN 'CLUB' ELSE 'SERVICE' END;
UPDATE notification n SET path = '/notices/' || x.notice_id
FROM (SELECT notification_id, min(notice_id::text) AS notice_id FROM notification_notice GROUP BY notification_id HAVING count(*) = 1) x
WHERE x.notification_id = n.id;
CREATE INDEX idx_notification_push_waiting ON notification (pushed_at) WHERE push_status = 'PENDING';
CREATE INDEX idx_notification_created ON notification (created_at);
