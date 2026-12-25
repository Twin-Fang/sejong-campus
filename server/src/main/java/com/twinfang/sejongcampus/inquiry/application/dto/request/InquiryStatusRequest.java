package com.twinfang.sejongcampus.inquiry.application.dto.request;

import com.twinfang.sejongcampus.inquiry.core.InquiryStatus;
import jakarta.validation.constraints.NotNull;

public record InquiryStatusRequest(
    @NotNull(message = "처리할 상태를 골라 주세요.") InquiryStatus status,
    @NotNull(message = "화면을 새로 고친 뒤 다시 시도해 주세요.") Long version) {
}
