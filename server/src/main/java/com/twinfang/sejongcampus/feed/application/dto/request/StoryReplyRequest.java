package com.twinfang.sejongcampus.feed.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/** clientMessageId는 답장마다 새로 만들고, 다시 보낼 때는 같은 값을 쓴다 */
public record StoryReplyRequest(
    @NotNull UUID clientMessageId,
    @NotBlank(message = "답장을 적어 주세요.") @Size(max = 900, message = "답장은 900자까지 쓸 수 있어요.") String content) {
}
