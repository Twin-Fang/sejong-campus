package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatReactionType;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.UUID;

/** 공감한 사람. 이름과 캐릭터는 이 방에서 보이는 대로이고, participantId는 회원이 아니라 이 방의 참여자 id다 */
public record ChatReactorResponse(UUID participantId, String name, Avatar avatar, String photoUrl, ChatReactionType type) {
}
