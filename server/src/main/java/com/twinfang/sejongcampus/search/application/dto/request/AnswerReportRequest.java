package com.twinfang.sejongcampus.search.application.dto.request;

import com.twinfang.sejongcampus.search.core.AnswerReportReason;
import jakarta.validation.constraints.NotNull;

public record AnswerReportRequest(@NotNull(message = "신고하는 이유를 골라 주세요.") AnswerReportReason reason) {
}
