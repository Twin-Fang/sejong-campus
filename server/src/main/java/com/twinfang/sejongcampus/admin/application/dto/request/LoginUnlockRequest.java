package com.twinfang.sejongcampus.admin.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record LoginUnlockRequest(
    @NotBlank(message = "학번이나 교번을 입력해 주세요.") String studentId) {
}
