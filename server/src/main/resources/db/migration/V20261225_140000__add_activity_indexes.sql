-- 관리자가 한 학생이나 모든 학생의 활동을 모아 볼 때 쓴다
CREATE INDEX idx_chat_participant_member_all ON chat_participant (member_id, created_at DESC);
CREATE INDEX idx_chat_message_moved ON chat_message (created_at DESC) WHERE type IN ('JOINED', 'LEFT');
CREATE INDEX idx_community_post_like_member ON community_post_like (member_id, created_at DESC);
CREATE INDEX idx_community_comment_like_member ON community_comment_like (member_id, created_at DESC);
CREATE INDEX idx_credit_history_created ON credit_history (created_at DESC);
