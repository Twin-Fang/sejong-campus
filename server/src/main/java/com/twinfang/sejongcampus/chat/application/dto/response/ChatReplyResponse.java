package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.util.UUID;

/**
 * 답장한 메시지. content는 글이고, 글이 없으면 "사진"이나 "이모티콘", 파일 이름이다. senderId는 이 방의 참여자 id다.
 * 숨겼거나, 들어오기 전의 것이거나, 차단한 사람의 것이면 모든 값이 null이다
 */
public record ChatReplyResponse(UUID id, Long seq, UUID senderId, String sender, String content) {

  public static final ChatReplyResponse UNAVAILABLE = ofId(null);

  /** 볼 수 있는지 확인하기 전의 값 */
  public static ChatReplyResponse ofId(UUID id) {
    return new ChatReplyResponse(id, null, null, null, null);
  }

  public static ChatReplyResponse of(ChatMessageResponse message) {
    String content = !message.text().isEmpty() ? message.text()
        : message.emoticon() != null ? message.content()
        : message.files().isEmpty() ? message.documents().stream().findFirst().map(FileResponse::originalName).orElse("") : "사진";
    return new ChatReplyResponse(message.id(), message.seq(), message.senderId(), message.sender(), content);
  }
}
