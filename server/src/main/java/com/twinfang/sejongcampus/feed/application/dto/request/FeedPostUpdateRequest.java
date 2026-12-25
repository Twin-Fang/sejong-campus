package com.twinfang.sejongcampus.feed.application.dto.request;

import com.twinfang.sejongcampus.feed.core.FeedAudience;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record FeedPostUpdateRequest(
    @NotNull @Size(max = 2000, message = "글은 2,000자까지 쓸 수 있어요.") String content,
    @NotNull(message = "누구에게 보여 줄지 골라 주세요.") FeedAudience audience) {
}
