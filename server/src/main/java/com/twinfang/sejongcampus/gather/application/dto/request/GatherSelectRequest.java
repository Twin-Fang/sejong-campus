package com.twinfang.sejongcampus.gather.application.dto.request;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import java.util.Set;
import java.util.UUID;

/** 함께할 지원자. 회원이 아니라 지원의 id다 */
public record GatherSelectRequest(@NotEmpty(message = "함께할 학생을 골라 주세요.") Set<@NotNull UUID> applicantIds) {
}
