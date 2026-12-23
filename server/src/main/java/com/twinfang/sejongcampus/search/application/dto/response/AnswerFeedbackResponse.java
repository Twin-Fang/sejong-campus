package com.twinfang.sejongcampus.search.application.dto.response;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminQuestionResponse;
import com.twinfang.sejongcampus.search.core.AnswerFeedbackReason;
import com.twinfang.sejongcampus.search.core.AnswerRating;
import java.time.Instant;

public record AnswerFeedbackResponse(AdminQuestionResponse question, AnswerRating rating, AnswerFeedbackReason reason,
    Instant ratedAt) {
}
