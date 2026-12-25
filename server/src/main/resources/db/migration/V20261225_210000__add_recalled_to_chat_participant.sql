-- 나간 1:1 상대에게 글에서 다시 말을 걸었는지. 상대는 다음 메시지가 올 때 다시 들어온다
ALTER TABLE chat_participant ADD COLUMN recalled BOOLEAN NOT NULL DEFAULT FALSE;
