package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.UUID;

/** avatar는 익명으로 들어온 사람이면 null이고, blocked는 내가 차단한 사람인지다. badge는 단체 방의 글쓴이나 운영진 표시이고 없으면 null이다 */
public record ChatParticipantResponse(UUID id, String name, Avatar avatar, boolean blocked, String badge) {
}
