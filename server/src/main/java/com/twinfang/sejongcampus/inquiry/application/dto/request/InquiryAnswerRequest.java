package com.twinfang.sejongcampus.inquiry.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record InquiryAnswerRequest(
    @NotBlank(message = "답변을 적어 주세요.") @Size(max = 2000, message = "답변은 2,000자까지 쓸 수 있어요.") String answer,
    @NotNull(message = "화면을 새로 고친 뒤 다시 시도해 주세요.") Long version) {
}
