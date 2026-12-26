package com.twinfang.sejongcampus.gather.application.dto.request;

import jakarta.validation.constraints.Size;
import java.util.UUID;

/** roleId는 역할이 있는 글에만, message는 지원받는 글에만 있다 */
public record GatherJoinRequest(UUID roleId, @Size(max = 300, message = "한마디는 300자까지 쓸 수 있어요.") String message) {

  public GatherJoinRequest {
    message = message == null ? "" : message.strip();
  }
}
