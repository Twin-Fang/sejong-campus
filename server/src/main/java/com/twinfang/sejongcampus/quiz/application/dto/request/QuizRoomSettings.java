package com.twinfang.sejongcampus.quiz.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** nickname은 별명을 쓸 수 있는 방에서 방장도 풀 때 방장이 쓸 이름이고, 아니면 비운다 */
public record QuizRoomSettings(
    @NotBlank(message = "방 이름을 적어 주세요.") @Size(max = 30, message = "방 이름은 30자까지 적을 수 있어요.") String name,
    @NotNull(message = "어떤 이름으로 함께할지 골라 주세요.") Boolean nicknameAllowed,
    @NotNull(message = "방장도 함께 풀지 골라 주세요.") Boolean hostPlays,
    String nickname) {
}
