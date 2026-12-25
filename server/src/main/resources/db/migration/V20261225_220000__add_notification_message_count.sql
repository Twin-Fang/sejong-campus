-- 방마다 하나로 묶은 채팅 알림에 온 메시지 수. 다른 알림은 늘 1이다
ALTER TABLE notification ADD COLUMN message_count INTEGER NOT NULL DEFAULT 1;
