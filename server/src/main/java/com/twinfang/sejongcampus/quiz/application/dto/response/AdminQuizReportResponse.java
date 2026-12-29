package com.twinfang.sejongcampus.quiz.application.dto.response;

import java.time.Instant;

public record AdminQuizReportResponse(String reason, String detail, String studentId, String studentName, Instant createdAt, Instant handledAt,
    String handledBy) {
}
