package com.twinfang.sejongcampus.appadmin.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record AppAdminCandidateRequest(@NotBlank(message = "학번을 입력해 주세요.") String studentId) {
}
