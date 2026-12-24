package com.twinfang.sejongcampus.chat.application.dto.response;

import java.util.List;

public record ChatRoomDetailResponse(ChatRoomResponse room, List<ChatParticipantResponse> participants) {
}
