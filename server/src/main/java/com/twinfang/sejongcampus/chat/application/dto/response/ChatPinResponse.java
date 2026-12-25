package com.twinfang.sejongcampus.chat.application.dto.response;

import java.time.Instant;

/** 들어오기 전의 메시지라도 고정했으면 보여 준다. pinnedBy는 고정한 사람의 이름이다 */
public record ChatPinResponse(ChatMessageResponse message, String pinnedBy, Instant pinnedAt) {

  public ChatPinResponse withMessage(ChatMessageResponse message) {
    return new ChatPinResponse(message, pinnedBy, pinnedAt);
  }
}
