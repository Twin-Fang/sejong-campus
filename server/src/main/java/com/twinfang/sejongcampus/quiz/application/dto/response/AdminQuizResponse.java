package com.twinfang.sejongcampus.quiz.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/** studentId와 studentName은 만든 학생이다. openReportCount는 처리 전인 신고의 수다 */
public record AdminQuizResponse(UUID id, String title, String studentId, String studentName, boolean completed, int questionCount, int roomCount,
    int reportCount, int openReportCount, String hiddenReason, Instant createdAt, Instant updatedAt) {
}
