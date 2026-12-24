package com.twinfang.sejongcampus.chat.application.dto.response;

import java.util.List;

/** 항상 번호가 작은 것부터다. 차단한 사람의 메시지와 숨긴 메시지는 빠지므로 번호가 이어지지 않을 수 있다 */
public record ChatMessagesResponse(List<ChatMessageResponse> messages, boolean hasMore) {
}
