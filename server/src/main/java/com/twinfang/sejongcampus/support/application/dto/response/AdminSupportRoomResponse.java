package com.twinfang.sejongcampus.support.application.dto.response;

import com.twinfang.sejongcampus.member.core.Avatar;
import java.time.Instant;
import java.util.UUID;

/**
 * 관리자가 학생 한 명과 말하는 방. 대화는 chatRoomId로 관리자의 채팅 API에서 읽는다. 아직 보낸 적이 없으면 chatRoomId와 last로 시작하는 것이 모두 null이다.
 * lastMessage는 마지막 메시지의 글이고 사진이나 파일만 보냈으면 비어 있다. lastOfficial은 그것을 세종캠퍼스가 보냈는지다
 */
public record AdminSupportRoomResponse(UUID memberId, String studentId, String name, String major, String grade, Avatar avatar, String photoUrl,
    UUID chatRoomId, boolean left, int unreadCount, String lastMessage, Boolean lastOfficial, Instant lastMessageAt) {
}
