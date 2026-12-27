package com.twinfang.sejongcampus.feed.application.dto.request;

import com.twinfang.sejongcampus.feed.core.FeedAudience;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** accountId가 있으면 그 단체의 이름으로 올리고 늘 모두에게 보인다. stickers는 아래에 놓인 것부터다 */
public record StoryCreateRequest(
    @NotNull(message = "사진을 골라 주세요.") UUID photoId,
    @NotNull @Size(max = 100, message = "글은 100자까지 쓸 수 있어요.") String content,
    @NotNull(message = "누구에게 보여 줄지 골라 주세요.") FeedAudience audience,
    UUID accountId,
    @NotNull @Size(max = 17, message = "스티커는 17개까지 얹을 수 있어요.") List<@NotNull @Valid StoryStickerRequest> stickers) {

  // 스티커를 모르는 이전 앱은 보내지 않는다
  public StoryCreateRequest {
    stickers = stickers == null ? List.of() : stickers;
  }
}
