package com.twinfang.sejongcampus.search.application.dto.request;

import com.twinfang.sejongcampus.search.core.AnswerReportStatus;
import jakarta.validation.constraints.NotNull;

public record AnswerReportStatusRequest(@NotNull AnswerReportStatus status) {
}
