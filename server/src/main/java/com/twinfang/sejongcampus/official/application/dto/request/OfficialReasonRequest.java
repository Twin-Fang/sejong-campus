package com.twinfang.sejongcampus.official.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** 계정을 멈추거나, 완전히 지우거나, 올린 것을 숨기는 까닭 */
public record OfficialReasonRequest(
    @NotBlank(message = "까닭을 적어 주세요.") @Size(max = 200, message = "까닭은 200자까지 쓸 수 있어요.") String reason) {
}
