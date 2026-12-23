package com.twinfang.sejongcampus.community.application.dto.response;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.core.ReportReason;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

// 신고된 글이나 댓글 하나. 신고한 학생의 정보는 넣지 않는다. 댓글이면 title은 댓글이 달린 글의 제목이다
public record ReportedContentResponse(CommunityTarget target, UUID id, String boardName, String title, String content,
    boolean hidden, Instant createdAt, Author author, List<Report> reports, Instant handledAt, String handledBy) {

  // restrictedUntil이 비어 있으면 지금은 이용 제한이 없다. pastRestrictions는 끝났거나 푼 이용 제한의 수다
  public record Author(String studentId, String name, String major, AuthorDisplay display, Instant restrictedUntil,
      int pastRestrictions) {
  }

  public ReportedContentResponse withReports(List<Report> reports) {
    return new ReportedContentResponse(target, id, boardName, title, content, hidden, createdAt, author, reports, handledAt,
        handledBy);
  }

  public record Report(ReportReason reason, String detail, Instant createdAt) {
  }
}
