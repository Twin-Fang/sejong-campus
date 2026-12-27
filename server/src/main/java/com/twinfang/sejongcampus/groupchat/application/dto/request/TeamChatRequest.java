package com.twinfang.sejongcampus.groupchat.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** 아무도 부르지 않고 만들 수 있다. 만든 뒤에 링크로 부른다 */
public record TeamChatRequest(
    @NotBlank(message = "채팅방 이름을 적어 주세요.") @Size(max = 30, message = "채팅방 이름은 30자까지 쓸 수 있어요.") String name,
    @NotNull @Size(max = 49, message = "팀 채팅방에는 50명까지 들어올 수 있어요.") List<@NotNull UUID> memberIds) {

  public TeamChatRequest {
    name = name == null ? null : name.strip();
  }
}
