package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * API와 실시간 채널이 함께 쓰는 메시지. senderId는 회원이 아니라 이 방의 참여자 id이고, 보낸 학생이 탈퇴했거나 NOTICE면 null이다.
 * avatar는 익명으로 들어온 사람이면 null이다. HIDDEN이면 content는 안내이고 files는 비어 있다.
 * 앱은 모르는 type을 content만 적은 안내로 보이므로 HIDDEN을 모르는 앱에서도 빈 말풍선이 되지 않는다
 */
public record ChatMessageResponse(UUID roomId, UUID id, long seq, ChatMessageType type, UUID senderId, String sender,
    Avatar avatar, String content, List<FileResponse> files, UUID clientMessageId, Instant createdAt) {

  public ChatMessageResponse withFiles(List<FileResponse> files) {
    return new ChatMessageResponse(roomId, id, seq, type, senderId, sender, avatar, content, files, clientMessageId, createdAt);
  }
}
