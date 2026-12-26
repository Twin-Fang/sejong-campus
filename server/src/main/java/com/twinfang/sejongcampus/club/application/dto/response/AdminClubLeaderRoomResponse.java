package com.twinfang.sejongcampus.club.application.dto.response;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 관리자가 회장단과 말하는 방. id로 보내고 닫으며, 대화는 chatRoomId로 관리자의 채팅 API에서 읽는다. clubs가 null이면 모든 동아리다 */
public record AdminClubLeaderRoomResponse(UUID id, UUID chatRoomId, String name, boolean presidentOnly, List<String> clubs, int memberCount,
    int unreadCount, boolean closed, Instant lastMessageAt) {
}
