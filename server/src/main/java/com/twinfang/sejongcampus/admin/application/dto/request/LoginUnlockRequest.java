package com.twinfang.sejongcampus.admin.application.dto.request;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

public record LoginUnlockRequest(
    @NotNull(message = "학번 8자리를 확인해 주세요.")
    @Pattern(regexp = "[0-9]{8}", message = "학번 8자리를 확인해 주세요.") String studentId) {
}
