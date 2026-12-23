package com.twinfang.sejongcampus.coursereview.application.dto.request;

import com.twinfang.sejongcampus.coursereview.core.ReviewModeration;
import jakarta.validation.constraints.NotNull;

public record ReviewModerationRequest(@NotNull ReviewModeration action) {
}
