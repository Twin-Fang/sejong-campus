package com.twinfang.sejongcampus.notification.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record ServiceMessageRequest(
    @NotBlank(message = "제목을 적어 주세요.") @Size(max = 50, message = "제목은 50자까지 적을 수 있어요.") String title,
    @NotBlank(message = "내용을 적어 주세요.") @Size(max = 200, message = "내용은 200자까지 적을 수 있어요.") String body) {
}
