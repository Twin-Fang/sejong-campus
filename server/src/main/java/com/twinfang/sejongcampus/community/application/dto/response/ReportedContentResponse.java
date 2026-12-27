package com.twinfang.sejongcampus.community.application.dto.response;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.core.ReportReason;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

// 신고된 글이나 댓글 하나. 댓글이면 title은 댓글이 달린 글의 제목이다.
// deletedAt은 학생이 지웠을 때만 있다. marketPostId는 장터 글이거나 장터 글에 단 댓글일 때만 있는 그 글의 ID이고, gatherPostId는 같이 하기의 글일 때 그렇다
public record ReportedContentResponse(CommunityTarget target, UUID id, UUID marketPostId, UUID gatherPostId, String boardName, String title, String content,
    boolean hidden, Instant createdAt, Author author, List<Report> reports, Instant handledAt, String handledBy,
    List<FileResponse> files, Instant deletedAt) {

  // suspended인데 suspendedUntil이 비어 있으면 영구 정지다. pastSuspensions는 끝났거나 푼 정지의 수다
  public record Author(UUID memberId, String studentId, String name, String major, AuthorDisplay display, boolean suspended,
      Instant suspendedUntil, int pastSuspensions) {
  }

  public ReportedContentResponse withReports(List<Report> reports) {
    return new ReportedContentResponse(target, id, marketPostId, gatherPostId, boardName, title, content, hidden, createdAt, author, reports, handledAt,
        handledBy, files, deletedAt);
  }

  public ReportedContentResponse withFiles(List<FileResponse> files) {
    return new ReportedContentResponse(target, id, marketPostId, gatherPostId, boardName, title, content, hidden, createdAt, author, reports, handledAt,
        handledBy, files, deletedAt);
  }

  public record Report(ReportReason reason, String detail, Instant createdAt, Reporter reporter) {
  }
}
