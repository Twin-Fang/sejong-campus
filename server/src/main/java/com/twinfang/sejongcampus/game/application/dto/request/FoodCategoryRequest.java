package com.twinfang.sejongcampus.game.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record FoodCategoryRequest(
    @NotBlank(message = "종류 이름을 적어 주세요.") @Size(max = 8, message = "종류 이름은 8자까지 적을 수 있어요.")
    @Pattern(regexp = "[^,\\t\\n]*", message = "쉼표는 빼고 적어 주세요.") String name) {

  public FoodCategoryRequest {
    name = name == null ? null : name.strip();
  }
}
