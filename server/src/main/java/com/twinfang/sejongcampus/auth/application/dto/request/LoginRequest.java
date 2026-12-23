package com.twinfang.sejongcampus.auth.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record LoginRequest(
    @NotBlank(message = "학번을 입력해 주세요") String studentId,
    @NotBlank(message = "비밀번호를 입력해 주세요") String password
) {

  // 로그에 비밀번호가 찍히지 않게 한다
  @Override
  public String toString() {
    return "LoginRequest[studentId=" + studentId + "]";
  }
}
