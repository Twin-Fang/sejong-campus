-- 어떻게 뽑는지. 비어 있으면(NULL) 서류만 본다. 이전 서버는 이 칸을 모르고 그대로 둔다
ALTER TABLE club_post ADD COLUMN recruit_process VARCHAR(30);

-- decision과 result_sent_at은 최종 결과다. 서류 합격은 document_passed_at에 따로 적어야 옛 앱이 최종 합격으로 보여 주지 않는다
-- available_slots는 답하기 전이면 NULL이고, 맞는 시간이 없으면 빈 목록이다. interview_at은 interview_sent_at이 있어야 지원자에게 보인다
ALTER TABLE club_recruit_application
    ADD COLUMN document_passed_at   TIMESTAMPTZ,
    ADD COLUMN result_message       VARCHAR(300),
    ADD COLUMN withdrawn_at         TIMESTAMPTZ,
    ADD COLUMN available_slots      JSONB,
    ADD COLUMN availability_note    VARCHAR(200),
    ADD COLUMN interview_at         TIMESTAMPTZ,
    ADD COLUMN interview_sent_at    TIMESTAMPTZ,
    ADD COLUMN change_reason        VARCHAR(200),
    ADD COLUMN change_kept_at       TIMESTAMPTZ;
-- 면접에서 나눈 이야기를 적기에 200자는 모자라다
ALTER TABLE club_recruit_application ALTER COLUMN memo TYPE VARCHAR(1000);

CREATE TABLE club_recruit_interview (
    post_id      UUID PRIMARY KEY REFERENCES club_post (id) ON DELETE CASCADE,
    windows      JSONB        NOT NULL,
    minutes      INTEGER      NOT NULL,
    capacity     INTEGER      NOT NULL,
    place        VARCHAR(300) NOT NULL,
    answer_until TIMESTAMPTZ  NOT NULL
);
