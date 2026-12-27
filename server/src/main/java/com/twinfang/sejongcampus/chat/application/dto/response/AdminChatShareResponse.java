package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatShareType;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.util.UUID;

/**
 * 관리자가 보는, 채팅으로 보낸 글이나 스토리. 학생에게 보이지 않는 것도 준다. official이면 memberId와 name은 단체의 것이고 studentId는 null이다.
 * content는 본문의 앞 100자, photo는 첫 사진이고 사진까지 지웠으면 null이다. expired는 24시간이 지난 스토리다. 줄까지 사라졌으면 type과 id 말고는 비어 있다
 */
public record AdminChatShareResponse(ChatShareType type, UUID id, UUID memberId, String studentId, String name, boolean official, String content,
    boolean hidden, Instant deletedAt, boolean expired, FileResponse photo) {

  public static AdminChatShareResponse ofId(ChatShareType type, UUID id) {
    return new AdminChatShareResponse(type, id, null, null, null, false, null, false, null, false, null);
  }

  public AdminChatShareResponse withPhoto(FileResponse photo) {
    return new AdminChatShareResponse(type, id, memberId, studentId, name, official, content, hidden, deletedAt, expired, photo);
  }
}
