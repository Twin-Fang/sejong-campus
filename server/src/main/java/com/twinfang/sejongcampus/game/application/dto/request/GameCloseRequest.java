package com.twinfang.sejongcampus.game.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** reason은 방장에게 보인다 */
public record GameCloseRequest(@NotBlank(message = "까닭을 적어 주세요.") @Size(max = 100, message = "까닭은 100자까지 적을 수 있어요.") String reason) {
}
