package com.twinfang.sejongcampus.game.application.dto.request;

import jakarta.validation.constraints.Min;

/** spinCount는 방장의 화면에 보이던 돌린 횟수다. 그사이 이미 돌렸으면 다시 돌리지 않는다 */
public record GameSpinRequest(@Min(0) int spinCount) {
}
