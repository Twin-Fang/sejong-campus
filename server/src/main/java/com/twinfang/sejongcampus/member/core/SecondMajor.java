package com.twinfang.sejongcampus.member.core;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record SecondMajor(@NotNull Kind kind, @NotBlank String department) {

  public enum Kind { DOUBLE, MINOR }
}
