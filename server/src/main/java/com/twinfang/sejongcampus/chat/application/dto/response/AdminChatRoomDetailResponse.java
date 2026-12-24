package com.twinfang.sejongcampus.chat.application.dto.response;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 관리자가 연 방. 방이 딸린 글을 지웠으면 post는 null이다. withdrawn은 탈퇴한 학생이 있던 방인지다 */
public record AdminChatRoomDetailResponse(AdminChatRoomResponse room, Post post, List<Participant> participants, boolean withdrawn,
    AdminChatMessagesResponse latest) {

  public record Post(String title, String content, boolean hidden) {
  }

  /** joinedAt은 처음 들어온 때다 */
  public record Participant(UUID memberId, String studentId, String name, Instant joinedAt, Instant leftAt) {
  }
}
