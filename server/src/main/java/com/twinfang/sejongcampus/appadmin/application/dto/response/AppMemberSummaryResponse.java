package com.twinfang.sejongcampus.appadmin.application.dto.response;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberSummaryResponse;
import java.time.Instant;
import java.util.UUID;

/** 앱의 학생 목록 한 줄 */
public record AppMemberSummaryResponse(UUID id, String studentId, String name, String major, Instant joinedAt, Instant lastSeenAt,
    boolean serviceSuspended, boolean communitySuspended, boolean examSuspended) {

  public static AppMemberSummaryResponse of(AdminMemberSummaryResponse member) {
    return new AppMemberSummaryResponse(member.id(), member.studentId(), member.name(), member.major(), member.joinedAt(), member.lastSeenAt(),
        member.serviceSuspended(), member.communitySuspended(), member.examSuspended());
  }
}
