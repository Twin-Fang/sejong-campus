package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatReactionType;
import java.util.List;
import java.util.UUID;

/**
 * 실시간으로 알리는 공감. 바뀐 것만이 아니라 이 메시지의 공감 전부를 받는 사람에 맞춰 담는다.
 * 받는 순서는 바뀔 수 있어 화면은 메시지마다 version이 큰 것만 따른다
 */
public record ChatReactionChangeResponse(UUID roomId, UUID messageId, long version, List<ChatReactionCountResponse> reactions,
    ChatReactionType myReaction) {
}
