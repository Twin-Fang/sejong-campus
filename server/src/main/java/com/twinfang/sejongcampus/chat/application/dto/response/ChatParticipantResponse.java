package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.UUID;

/**
 * avatar는 익명으로 들어온 사람이면 null이고, blocked는 내가 차단한 사람인지다. badge는 단체 방의 글쓴이나 운영진 표시이고 없으면 null이다.
 * lastReadSeq는 이 사람이 읽은 마지막 번호다. 들어올 때 그 전 번호까지 읽은 것이 되므로 들어오기 전의 메시지는 안 읽은 것으로 세지 않는다
 */
public record ChatParticipantResponse(UUID id, String name, Avatar avatar, String photoUrl, boolean blocked, String badge, long lastReadSeq) {
}
