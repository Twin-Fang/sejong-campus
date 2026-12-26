package com.twinfang.sejongcampus.chat.application.dto.request;

import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

// clientMessageId는 보내는 쪽이 메시지마다 새로 만들고, 다시 보낼 때는 같은 값을 쓴다. fileIds는 먼저 올린 사진(CHAT_IMAGE), documentIds는 문서(CHAT_FILE)이고 없으면 null이다.
// replyToId는 답장할 메시지이고 답장이 아니면 null이다. emoticonId를 주면 글과 파일은 비운다
public record ChatMessageRequest(
    @NotNull UUID clientMessageId,
    @NotNull @Size(max = 1000, message = "메시지는 1,000자까지 쓸 수 있어요.") String content,
    @Size(max = 5, message = "사진은 5장까지 보낼 수 있어요.") List<@NotNull UUID> fileIds,
    @Size(max = 5, message = "파일은 5개까지 보낼 수 있어요.") List<@NotNull UUID> documentIds,
    UUID replyToId,
    UUID emoticonId) {

  @AssertTrue(message = "이모티콘은 글이나 파일과 따로 보내 주세요.")
  public boolean isEmoticonAlone() {
    return emoticonId == null || content == null || content.isBlank() && fileIds.isEmpty() && documentIds.isEmpty();
  }

  public ChatMessageRequest {
    fileIds = fileIds == null ? List.of() : fileIds;
    documentIds = documentIds == null ? List.of() : documentIds;
  }
}
