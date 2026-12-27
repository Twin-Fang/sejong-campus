package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Author;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Report;
import com.twinfang.sejongcampus.emoticon.application.dto.response.SentEmoticonResponse;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 신고된 메시지 하나. title과 targetId는 방이 딸린 글의 것이고, 보낸 학생이 탈퇴했으면 author는 null이다.
 * 다른 참여자의 정보는 넣지 않는다
 */
public record ReportedMessageResponse(UUID id, UUID roomId, ChatRoomKind kind, UUID targetId, String title, String content, boolean hidden,
    Instant createdAt, Author author, List<Report> reports, Instant handledAt, String handledBy, List<FileResponse> files,
    SentEmoticonResponse emoticon, AdminChatShareResponse shared) {

  public ReportedMessageResponse with(List<Report> reports, List<FileResponse> files, SentEmoticonResponse emoticon, AdminChatShareResponse shared) {
    return new ReportedMessageResponse(id, roomId, kind, targetId, title, content, hidden, createdAt, author, reports, handledAt, handledBy, files, emoticon, shared);
  }
}
