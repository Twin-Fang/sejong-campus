package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record InterviewChangeRequest(
    @NotBlank(message = "까닭과 되는 시간을 적어 주세요.") @Size(max = 200, message = "200자까지 쓸 수 있어요.") String reason) {
}
