package com.twinfang.sejongcampus.chat.application.dto.response;

import java.util.List;

/** pin은 고정한 공지이고 없으면 null이다. 바뀌면 NOTICE 메시지가 오므로 그때 다시 받는다 */
public record ChatRoomDetailResponse(ChatRoomResponse room, List<ChatParticipantResponse> participants, ChatPinResponse pin) {
}
