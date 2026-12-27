package com.twinfang.sejongcampus.todo.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;

/** repeatDays가 비어 있으면 한 번만, 7개면 매일, 그 밖에는 고른 요일마다 한다. 반복이면 date부터 시작한다 */
public record TodoRequest(
    @NotBlank(message = "할 일을 적어 주세요.") @Size(max = 100, message = "할 일은 100자까지 적을 수 있어요.") String content,
    @NotNull(message = "분류를 골라 주세요.") UUID categoryId,
    @NotNull(message = "날짜를 골라 주세요.") LocalDate date,
    @NotNull(message = "반복을 골라 주세요.") Set<@NotNull(message = "요일을 다시 골라 주세요.") DayOfWeek> repeatDays) {
}
