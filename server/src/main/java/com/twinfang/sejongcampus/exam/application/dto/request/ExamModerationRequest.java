package com.twinfang.sejongcampus.exam.application.dto.request;

import com.twinfang.sejongcampus.exam.core.ExamModeration;
import jakarta.validation.constraints.NotNull;

public record ExamModerationRequest(@NotNull ExamModeration action) {
}
