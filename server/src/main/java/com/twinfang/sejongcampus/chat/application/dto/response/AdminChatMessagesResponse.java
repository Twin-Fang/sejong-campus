package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.emoticon.application.dto.response.SentEmoticonResponse;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 숨긴 것과 안내까지 모두 있는 대화. 번호가 작은 것부터다 */
public record AdminChatMessagesResponse(List<Message> messages, boolean hasMore) {

  /** 보낸 학생이 탈퇴했거나 NOTICE면 memberId가 null이다. 세종캠퍼스 이름으로 보냈으면 adminName이 보낸 관리자다 */
  public record Message(UUID id, long seq, ChatMessageType type, UUID memberId, String studentId, String name, String content,
      boolean hidden, Instant createdAt, List<FileResponse> files, String adminName,
      SentEmoticonResponse emoticon, AdminChatShareResponse shared, List<AdminChatReactionResponse> reactions) {

    public Message with(List<FileResponse> files, SentEmoticonResponse emoticon, AdminChatShareResponse shared,
        List<AdminChatReactionResponse> reactions) {
      return new Message(id, seq, type, memberId, studentId, name, content, hidden, createdAt, files, adminName, emoticon, shared, reactions);
    }
  }
}
