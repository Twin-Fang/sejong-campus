package com.twinfang.sejongcampus.search.application.dto.response;

import com.twinfang.sejongcampus.search.core.AnswerFeedbackReason;
import com.twinfang.sejongcampus.search.core.AnswerRating;
import com.twinfang.sejongcampus.search.infrastructure.entity.QuestionHistory;
import com.twinfang.sejongcampus.search.infrastructure.repository.AnswerFeedbackRepository.AnswerFeedback;
import java.time.Instant;
import java.util.UUID;

// 평가하지 않은 답변이면 rating이 null이고, 이유를 고르지 않았으면 feedbackReason이 null이다
public record QuestionHistoryResponse(UUID id, String question, SearchResponse response, Instant askedAt, boolean reported,
    AnswerRating rating, AnswerFeedbackReason feedbackReason) {

  public static QuestionHistoryResponse of(QuestionHistory history, boolean reported, AnswerFeedback feedback) {
    return new QuestionHistoryResponse(history.getId(), history.getQuestion(), history.getResponse(), history.getCreatedAt(),
        reported, feedback == null ? null : feedback.rating(), feedback == null ? null : feedback.reason());
  }
}
