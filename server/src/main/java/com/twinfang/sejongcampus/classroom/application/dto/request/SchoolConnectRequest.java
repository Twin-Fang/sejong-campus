package com.twinfang.sejongcampus.classroom.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record SchoolConnectRequest(@NotBlank(message = "포털 비밀번호를 입력해 주세요.") String password) {

  // 로그에 비밀번호가 찍히지 않게 한다
  @Override
  public String toString() {
    return "SchoolConnectRequest[]";
  }
}
