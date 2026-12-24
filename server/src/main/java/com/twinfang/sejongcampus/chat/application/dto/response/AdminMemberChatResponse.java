package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import java.time.Instant;
import java.util.UUID;

/** 한 학생이 들어갔던 방. 지금 있으면 leftAt이, 보낸 메시지가 없으면 lastSentAt이 null이다 */
public record AdminMemberChatResponse(UUID roomId, ChatRoomKind kind, String title, Instant joinedAt, Instant leftAt, int messageCount,
    Instant lastSentAt) {
}
