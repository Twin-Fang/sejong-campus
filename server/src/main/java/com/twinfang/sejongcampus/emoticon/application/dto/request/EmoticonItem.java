package com.twinfang.sejongcampus.emoticon.application.dto.request;

import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/** 이미 있는 그림이면 id를, 새로 올린 그림이면 fileId를 준다 */
public record EmoticonItem(
    UUID id,
    UUID fileId,
    @NotBlank(message = "그림마다 짧은 이름을 적어 주세요.") @Size(max = 10, message = "그림 이름은 10자까지 쓸 수 있어요.") String name) {

  @AssertTrue(message = "그림을 다시 골라 주세요.")
  public boolean isChosen() {
    return (id == null) != (fileId == null);
  }
}
