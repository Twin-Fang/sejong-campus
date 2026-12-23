package com.twinfang.sejongcampus.academic.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record AcademicReceiveRequest(@NotBlank(message = "비밀번호를 입력해 주세요") String password) {

  // 로그에 비밀번호가 찍히지 않게 한다
  @Override
  public String toString() {
    return "AcademicReceiveRequest[]";
  }
}
