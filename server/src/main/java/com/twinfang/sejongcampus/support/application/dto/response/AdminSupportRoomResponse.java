package com.twinfang.sejongcampus.support.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/** 관리자가 학생 한 명과 말하는 방. 대화는 chatRoomId로 관리자의 채팅 API에서 읽는다. 아직 보낸 적이 없으면 chatRoomId와 lastMessageAt이 null이다 */
public record AdminSupportRoomResponse(UUID memberId, String studentId, String name, UUID chatRoomId, boolean left, int unreadCount,
    Instant lastMessageAt) {
}
