package com.twinfang.sejongcampus.mission.application.dto;

import com.twinfang.sejongcampus.mission.core.EventMethod;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;

public record MissionEventRequest(
    @NotBlank(message = "이름을 적어 주세요.") @Size(max = 40, message = "이름은 40자까지 적을 수 있어요.") String title,
    @NotNull @Size(max = 100, message = "설명은 100자까지 적을 수 있어요.") String description,
    @NotNull EventMethod method,
    @Size(max = 500, message = "주소는 500자까지 적을 수 있어요.") String url,
    @Size(max = 20, message = "코드는 20자까지 적을 수 있어요.") String code,
    @NotNull Instant startsAt,
    @NotNull Instant endsAt,
    @Min(value = 1, message = "보상은 1 이상이어야 해요.") @Max(value = 100_000, message = "보상이 너무 커요.") int reward,
    @Min(value = 1, message = "지급 한도는 1 이상이어야 해요.") @Max(value = 1_000_000, message = "지급 한도가 너무 커요.") int claimLimit,
    boolean enabled) {
}
