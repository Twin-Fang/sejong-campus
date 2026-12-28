package com.twinfang.sejongcampus.member.application.dto.response;

import com.twinfang.sejongcampus.community.application.dto.response.Reporter;
import com.twinfang.sejongcampus.community.core.ReportReason;
import com.twinfang.sejongcampus.member.core.Avatar;
import com.twinfang.sejongcampus.member.core.Introduction;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

// 신고된 프로필 하나
public record ReportedProfileResponse(UUID memberId, String studentId, String name, String major, Introduction introduction,
    Avatar avatar, String photoUrl, boolean hidden, List<Report> reports, Instant handledAt, String handledBy) {

  public record Report(ReportReason reason, String detail, Instant createdAt, Reporter reporter) {
  }
}
