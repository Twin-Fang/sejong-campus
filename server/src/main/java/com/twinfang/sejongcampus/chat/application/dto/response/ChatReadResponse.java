package com.twinfang.sejongcampus.chat.application.dto.response;

import java.util.UUID;

/** 실시간으로 알리는 읽음. 이 참여자가 seq까지 읽었다. 받는 순서는 바뀔 수 있어 화면은 큰 번호만 따른다 */
public record ChatReadResponse(UUID roomId, UUID participantId, long seq) {
}
