package com.twinfang.sejongcampus.promotion.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;

/** claimBy는 새로 뽑힌 학생이 받는 기한이다 */
public record RedrawRequest(
    @NotBlank(message = "까닭을 적어 주세요.") @Size(max = 100, message = "까닭은 100자까지 적을 수 있어요.") String reason,
    @NotNull(message = "받는 기한을 골라 주세요.") Instant claimBy) {
}
