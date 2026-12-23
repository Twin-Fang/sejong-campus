package com.twinfang.sejongcampus.notification.application.dto.request;

import com.twinfang.sejongcampus.notification.core.DevicePlatform;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record DeviceRequest(@NotBlank @Size(max = 1000) String token, @NotNull DevicePlatform platform) {

  // 기기 토큰이 로그에 남지 않게 한다
  @Override
  public String toString() {
    return "DeviceRequest";
  }
}
