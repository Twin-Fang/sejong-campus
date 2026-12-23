package com.twinfang.sejongcampus.coursereview.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record ReviewReportRequest(@NotBlank(message = "신고하는 이유를 적어 주세요.") @Size(max = 200) String reason) {
}
