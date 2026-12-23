package com.twinfang.sejongcampus.admin.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record WithdrawMemberRequest(@NotBlank(message = "학번을 적어 주세요.") String studentId) {
}
