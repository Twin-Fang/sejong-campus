package com.twinfang.sejongcampus.coursereview.application.dto.response;

import com.twinfang.sejongcampus.community.application.dto.response.Reporter;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record ReportedReviewResponse(UUID id, String courseName, String instructor, int rating, String content, List<Report> reports,
    Instant createdAt, Instant hiddenAt, String hiddenBy) {

  public ReportedReviewResponse withReports(List<Report> reports) {
    return new ReportedReviewResponse(id, courseName, instructor, rating, content, reports, createdAt, hiddenAt, hiddenBy);
  }

  public record Report(String reason, Instant createdAt, Reporter reporter) {
  }
}
