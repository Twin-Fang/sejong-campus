package com.twinfang.sejongcampus.studentnews.application.dto.response;

import com.twinfang.sejongcampus.studentnews.core.StudentNewsReportReason;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 신고된 소식 하나. visible이면 지금 학생에게 보인다 */
public record ReportedStudentNewsResponse(UUID id, String title, String hostName, List<StudentNewsReportReason> reasons, Instant reportedAt,
    Instant handledAt, String handledBy, boolean visible) {

}
