package com.twinfang.sejongcampus.quiz.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/** 내 퀴즈 목록의 한 줄. lastOpenedAt은 마지막으로 방을 연 때이고 연 적이 없으면 null이다 */
public record QuizSummaryResponse(UUID id, String title, boolean completed, int questionCount, String hiddenReason, Instant lastOpenedAt, Instant updatedAt) {
}
