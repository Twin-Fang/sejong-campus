-- 답변은 물어본 학생만 볼 수 있어 평가도 답변마다 하나다. 탈퇴하면 질문 기록과 함께 지운다
CREATE TABLE answer_feedback (
    question_history_id UUID PRIMARY KEY REFERENCES question_history (id) ON DELETE CASCADE,
    rating              VARCHAR(20) NOT NULL,
    reason              VARCHAR(20),
    rated_at            TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_answer_feedback_rating ON answer_feedback (rating, rated_at DESC);

-- 지금 지침과 새 지침으로 만든 두 답변. chosen이 없으면 아직 고르지 않은 것이다.
-- 지침을 바꾸면 결과를 새로 세도록 그때의 지침을 함께 남긴다
CREATE TABLE answer_comparison (
    id                  UUID PRIMARY KEY,
    question_history_id UUID        NOT NULL UNIQUE REFERENCES question_history (id) ON DELETE CASCADE,
    current_prompt      TEXT        NOT NULL,
    candidate_prompt    TEXT        NOT NULL,
    current_response    JSONB       NOT NULL,
    candidate_response  JSONB       NOT NULL,
    chosen              VARCHAR(20),
    created_at          TIMESTAMPTZ NOT NULL,
    updated_at          TIMESTAMPTZ NOT NULL
);
CREATE INDEX idx_answer_comparison_created_at ON answer_comparison (created_at);
