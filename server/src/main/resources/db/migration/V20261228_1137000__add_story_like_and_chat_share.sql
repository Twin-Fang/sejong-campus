-- 스토리에 하트를 누른 때. 누르지 않았거나 취소했으면 비어 있다. 본 기록과 함께 지워지게 같은 줄에 둔다
ALTER TABLE story_view ADD COLUMN liked_at TIMESTAMPTZ;

-- 채팅으로 보낸 피드의 글이나 스토리. 지워지면 볼 수 없다고 알리려고 id를 남겨 두므로 외래 키를 걸지 않는다
ALTER TABLE chat_message ADD COLUMN shared_type VARCHAR(20);
ALTER TABLE chat_message ADD COLUMN shared_id UUID;
