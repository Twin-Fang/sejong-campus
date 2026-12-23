package com.twinfang.sejongcampus.member.core;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record SecondMajor(@NotNull Kind kind, @NotBlank @Size(max = 40, message = "학과 이름을 확인해 주세요.") String department) {

  public enum Kind { DOUBLE, MINOR }
}
