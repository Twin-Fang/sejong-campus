package com.twinfang.sejongcampus.admin.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record AdminLoginRequest(@NotBlank String username, @NotBlank String password) {

  // 요청 객체가 로그에 찍혀도 값이 남지 않게 한다
  @Override
  public String toString() {
    return "AdminLoginRequest";
  }
}
