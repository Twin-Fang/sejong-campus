package com.twinfang.sejongcampus.feed.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/** parentId가 있으면 그 댓글의 답글이다. accountId가 있으면 그 단체의 이름으로 단다 */
public record FeedCommentCreateRequest(
    UUID parentId,
    @NotBlank(message = "댓글을 적어 주세요.") @Size(max = 1000, message = "댓글은 1,000자까지 쓸 수 있어요.") String content,
    UUID accountId) {
}
