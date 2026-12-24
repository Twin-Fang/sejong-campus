package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record ClubChatRoomRequest(
    @NotBlank(message = "채팅방 이름을 적어 주세요.") @Size(max = 30, message = "채팅방 이름은 30자까지 쓸 수 있어요.") String name) {

  public ClubChatRoomRequest {
    name = name == null ? null : name.strip();
  }
}
