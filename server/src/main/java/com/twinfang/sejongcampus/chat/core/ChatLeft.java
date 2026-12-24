package com.twinfang.sejongcampus.chat.core;

import java.util.UUID;

/**
 * 회원이 단체 방이나 1:1 방에서 스스로 나갔다. 나가기와 같은 트랜잭션에서 @EventListener로 받아 참여 취소 같은 일을 함께 한다.
 * 다른 서비스가 ChatRoomService.remove로 내보낸 때에는 발행하지 않는다
 */
public record ChatLeft(ChatRoomKind kind, UUID targetId, UUID memberId) {
}
