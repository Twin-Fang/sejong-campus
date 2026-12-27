package com.twinfang.sejongcampus.coursereview.application.dto.response;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.community.application.dto.response.Reporter;
import com.twinfang.sejongcampus.coursereview.core.Attendance;
import com.twinfang.sejongcampus.coursereview.core.Grading;
import com.twinfang.sejongcampus.coursereview.core.Teamwork;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 관리자에게만 준다. memberId, studentId, name은 강의평을 쓴 학생이다. deletedAt은 학생이 지웠을 때만 있다 */
public record ReportedReviewResponse(UUID id, String courseName, String instructor, int rating, String content, UUID memberId,
    String studentId, String name, List<Report> reports, Instant createdAt, Instant hiddenAt, String hiddenBy, Instant deletedAt,
    Teamwork teamwork, Grading grading, Attendance attendance, Term term) {

  public ReportedReviewResponse withReports(List<Report> reports) {
    return new ReportedReviewResponse(id, courseName, instructor, rating, content, memberId, studentId, name, reports, createdAt, hiddenAt,
        hiddenBy, deletedAt, teamwork, grading, attendance, term);
  }

  public record Report(String reason, Instant createdAt, Reporter reporter) {
  }
}
