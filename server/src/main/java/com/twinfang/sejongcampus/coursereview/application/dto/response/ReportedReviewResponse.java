package com.twinfang.sejongcampus.coursereview.application.dto.response;

import com.twinfang.sejongcampus.community.application.dto.response.Reporter;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 관리자에게만 준다. memberId, studentId, name은 강의평을 쓴 학생이다 */
public record ReportedReviewResponse(UUID id, String courseName, String instructor, int rating, String content, UUID memberId,
    String studentId, String name, List<Report> reports, Instant createdAt, Instant hiddenAt, String hiddenBy) {

  public ReportedReviewResponse withReports(List<Report> reports) {
    return new ReportedReviewResponse(id, courseName, instructor, rating, content, memberId, studentId, name, reports, createdAt, hiddenAt,
        hiddenBy);
  }

  public record Report(String reason, Instant createdAt, Reporter reporter) {
  }
}
