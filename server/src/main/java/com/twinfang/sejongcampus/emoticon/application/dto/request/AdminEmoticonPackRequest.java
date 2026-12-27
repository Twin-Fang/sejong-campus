package com.twinfang.sejongcampus.emoticon.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

/** 새로 만들 때는 version이 null이다. 기본 묶음은 그림이 8개보다 적어도 된다 */
public record AdminEmoticonPackRequest(
    @NotBlank(message = "이모티콘 이름을 적어 주세요.") @Size(max = 20, message = "이모티콘 이름은 20자까지 쓸 수 있어요.") String name,
    @NotBlank(message = "소개를 적어 주세요.") @Size(max = 100, message = "소개는 100자까지 쓸 수 있어요.") String summary,
    @NotBlank(message = "만든 사람을 적어 주세요.") @Size(max = 30, message = "만든 사람은 30자까지 쓸 수 있어요.") String maker,
    @NotNull @Size(min = 1, max = 24, message = "그림은 1개부터 24개까지 넣을 수 있어요.") List<@Valid @NotNull EmoticonItem> emoticons,
    boolean defaultPack,
    Long version) {

  @AssertTrue(message = "그림은 8개부터 24개까지 넣을 수 있어요.")
  public boolean isEnough() {
    return defaultPack || emoticons == null || emoticons.size() >= 8;
  }
}
