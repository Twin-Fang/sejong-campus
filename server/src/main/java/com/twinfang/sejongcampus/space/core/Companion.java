package com.twinfang.sejongcampus.space.core;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

// 함께 쓰는 사람. 다른 학생의 정보라 학교에 보낼 때만 쓰고 저장하거나 로그에 남기지 않는다
public record Companion(
    @NotNull(message = "학번 8자리를 확인해 주세요.") @Pattern(regexp = "\\d{8}", message = "학번 8자리를 확인해 주세요.") String studentId,
    // 학교는 여러 사람을 |로 이어서 받는다
    @NotNull(message = "이름을 다시 확인해 주세요.") @Pattern(regexp = "[\\p{L}][\\p{L} .'-]{0,29}", message = "이름을 다시 확인해 주세요.") String name) {

  @Override
  public String toString() {
    return "Companion[]";
  }
}
