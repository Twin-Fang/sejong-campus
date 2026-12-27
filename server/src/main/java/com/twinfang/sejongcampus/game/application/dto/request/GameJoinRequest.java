package com.twinfang.sejongcampus.game.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record GameJoinRequest(
    @NotBlank(message = "방에서 쓸 이름을 적어 주세요.") @Size(max = 6, message = "이름은 6자까지 적을 수 있어요.") String nickname) {
}
