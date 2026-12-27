package com.twinfang.sejongcampus.feed.application.dto.request;

import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** clientMessageId는 보낼 때마다 새로 만들고, 다시 보낼 때는 같은 값을 쓴다. roomIds는 채팅방, friendIds는 친구의 회원 id이고 없으면 null이다. content도 없으면 null이다 */
public record FeedShareRequest(
    @NotNull UUID clientMessageId,
    List<@NotNull UUID> roomIds,
    List<@NotNull UUID> friendIds,
    @Size(max = 1000, message = "메시지는 1,000자까지 쓸 수 있어요.") String content) {

  private static final int MAX_TARGETS = 10;

  public FeedShareRequest {
    roomIds = roomIds == null ? List.of() : roomIds;
    friendIds = friendIds == null ? List.of() : friendIds;
    content = content == null ? "" : content;
  }

  @AssertTrue(message = "보낼 곳을 1곳부터 10곳까지 골라 주세요.")
  public boolean isTargetCountAllowed() {
    int count = roomIds.size() + friendIds.size();
    return count > 0 && count <= MAX_TARGETS;
  }
}
