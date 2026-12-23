package com.twinfang.sejongcampus.search.application.dto.request;

import com.twinfang.sejongcampus.search.core.AnswerFeedbackReason;
import com.twinfang.sejongcampus.search.core.AnswerRating;
import jakarta.validation.constraints.NotNull;

// reason은 싫어요일 때만 저장하고, 고르지 않아도 된다
public record AnswerFeedbackRequest(@NotNull(message = "좋아요나 싫어요를 골라 주세요.") AnswerRating rating,
    AnswerFeedbackReason reason) {
}
