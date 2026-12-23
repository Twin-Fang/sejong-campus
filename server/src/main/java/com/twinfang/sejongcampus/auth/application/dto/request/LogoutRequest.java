package com.twinfang.sejongcampus.auth.application.dto.request;

import jakarta.validation.constraints.NotBlank;

// 앱만 보낸다. 로그아웃한 기기에 알림이 가지 않게 토큰을 지운다
public record LogoutRequest(@NotBlank String deviceToken) {

  // 기기 토큰이 로그에 남지 않게 한다
  @Override
  public String toString() {
    return "LogoutRequest";
  }
}
