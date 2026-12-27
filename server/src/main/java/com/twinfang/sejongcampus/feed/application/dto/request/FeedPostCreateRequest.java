package com.twinfang.sejongcampus.feed.application.dto.request;

import com.twinfang.sejongcampus.feed.core.FeedAudience;
import com.twinfang.sejongcampus.feed.core.FeedRatio;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** photoIds는 먼저 올린 사진을 보일 차례대로 담는다. accountId가 있으면 그 단체의 이름으로 올리고 늘 모두에게 보인다 */
public record FeedPostCreateRequest(
    @NotNull(message = "사진을 골라 주세요.") @Size(min = 1, max = 10, message = "사진은 1장부터 10장까지 올릴 수 있어요.") List<@NotNull UUID> photoIds,
    @NotNull @Size(max = 2000, message = "글은 2,000자까지 쓸 수 있어요.") String content,
    @NotNull(message = "사진 비율을 골라 주세요.") FeedRatio ratio,
    @NotNull(message = "누구에게 보여 줄지 골라 주세요.") FeedAudience audience,
    UUID accountId) {
}
