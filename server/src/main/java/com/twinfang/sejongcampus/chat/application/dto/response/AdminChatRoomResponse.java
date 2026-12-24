package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import java.time.Instant;
import java.util.UUID;

/** 관리자가 보는 방. members는 먼저 들어온 세 명이고 memberCount는 나간 사람까지 센다. 대화가 없었으면 lastMessageAt은 null이다 */
public record AdminChatRoomResponse(UUID id, ChatRoomKind kind, UUID targetId, String title, String members, int memberCount,
    Instant createdAt, Instant lastMessageAt) {
}
