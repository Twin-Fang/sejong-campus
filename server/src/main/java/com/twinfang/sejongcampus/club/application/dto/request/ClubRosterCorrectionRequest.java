package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record ClubRosterCorrectionRequest(
    @NotBlank(message = "고칠 점을 적어 주세요.") @Size(max = 200, message = "고칠 점을 200자까지 적어 주세요.") String message) {
}
