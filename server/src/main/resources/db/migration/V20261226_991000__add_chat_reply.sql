-- 답장한 메시지. 같은 방의 것만 가리킨다
ALTER TABLE chat_message ADD COLUMN reply_to_id UUID REFERENCES chat_message (id) ON DELETE SET NULL;
CREATE INDEX idx_chat_message_reply_to ON chat_message (reply_to_id) WHERE reply_to_id IS NOT NULL;
-- 스토리에 한 답장인지와 그 스토리. 스토리는 이틀 뒤에 지우지만 id는 남겨 두므로 외래 키를 걸지 않는다
ALTER TABLE chat_message ADD COLUMN story_reply BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE chat_message ADD COLUMN story_id UUID;

-- 지금까지 서버가 내용 앞에 붙이던 말을 뺀다. 어느 스토리인지는 남아 있지 않아 story_id가 비어 있다.
-- story_reply이면서 story_id가 비어 있는 줄은 여기서 바꾼 것뿐이라, 같은 말을 앞에 붙이면 되돌릴 수 있다
UPDATE chat_message s SET story_reply = TRUE, content = substr(s.content, length(E'스토리에 답장했어요\n\n') + 1)
FROM chat_room r
WHERE r.id = s.room_id AND r.kind = 'FRIEND_DIRECT' AND s.type = 'MESSAGE' AND s.content ~ E'^스토리에 답장했어요\n\n[^[:space:]]';
