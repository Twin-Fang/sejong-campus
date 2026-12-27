package com.twinfang.sejongcampus.official.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record OfficialOperatorRequest(@NotBlank(message = "학번을 적어 주세요.") String studentId) {
}
