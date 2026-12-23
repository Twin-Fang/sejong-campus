package com.twinfang.sejongcampus.admin.application.dto.request;

import jakarta.validation.constraints.NotNull;

public record SettingUpdateRequest(@NotNull String value) {

  // 비밀 값이 로그에 남지 않게 한다
  @Override
  public String toString() {
    return "SettingUpdateRequest";
  }
}
