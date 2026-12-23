package com.twinfang.sejongcampus.search.application.dto.request;

import com.twinfang.sejongcampus.search.core.AnswerVersion;
import jakarta.validation.constraints.NotNull;

public record AnswerChoiceRequest(@NotNull(message = "더 좋은 답변을 골라 주세요.") AnswerVersion chosen) {
}
