package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatReactionType;
import java.util.List;
import java.util.UUID;

/** 관리자에게 보이는 공감 한 종류. 먼저 한 사람부터다 */
public record AdminChatReactionResponse(ChatReactionType type, int count, List<Reactor> members) {

  public record Reactor(UUID memberId, String studentId, String name) {
  }
}
