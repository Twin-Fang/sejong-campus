package com.twinfang.sejongcampus.feed.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record QuestionAnswerRequest(
    @NotBlank(message = "답을 적어 주세요.") @Size(max = 300, message = "답은 300자까지 쓸 수 있어요.") String content) {
}
