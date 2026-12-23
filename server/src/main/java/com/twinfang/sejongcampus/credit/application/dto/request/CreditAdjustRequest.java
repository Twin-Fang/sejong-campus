package com.twinfang.sejongcampus.credit.application.dto.request;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

// 양수면 지급하고 음수면 회수한다
public record CreditAdjustRequest(
    @NotNull @Min(-100_000) @Max(100_000) Integer amount, @NotBlank @Size(max = 100) String reason) {
}
