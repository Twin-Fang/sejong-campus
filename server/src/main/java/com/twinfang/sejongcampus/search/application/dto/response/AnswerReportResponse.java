package com.twinfang.sejongcampus.search.application.dto.response;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminQuestionResponse;
import com.twinfang.sejongcampus.search.core.AnswerReportReason;
import com.twinfang.sejongcampus.search.core.AnswerReportStatus;
import java.time.Instant;

public record AnswerReportResponse(AdminQuestionResponse question, AnswerReportReason reason, AnswerReportStatus status,
    Instant reportedAt, Instant handledAt, String handledBy) {
}
