-- 답변은 물어본 학생만 볼 수 있어 신고도 답변마다 하나다. 탈퇴하면 질문 기록과 함께 지운다
CREATE TABLE answer_report (
    question_history_id UUID PRIMARY KEY REFERENCES question_history (id) ON DELETE CASCADE,
    reason              VARCHAR(20) NOT NULL,
    status              VARCHAR(20) NOT NULL DEFAULT 'OPEN',
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    handled_at          TIMESTAMPTZ,
    handled_by          VARCHAR(255)
);
CREATE INDEX idx_answer_report_status ON answer_report (status, created_at DESC);
