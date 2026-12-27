package com.twinfang.sejongcampus.game.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/** removeImage는 고칠 때 올린 그림을 뺀다는 뜻이고 없으면 그대로 둔다 */
public record FoodRequest(
    @NotBlank(message = "음식 이름을 적어 주세요.") @Size(max = 12, message = "음식 이름은 12자까지 적을 수 있어요.")
    @Pattern(regexp = "[^,\\t\\n]*", message = "쉼표는 빼고 적어 주세요.") String name,
    @NotNull UUID categoryId,
    Boolean removeImage) {

  public FoodRequest {
    name = name == null ? null : name.strip();
    removeImage = removeImage != null && removeImage;
  }
}
