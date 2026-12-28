package com.twinfang.sejongcampus.appadmin.application.dto.response;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberResponse;
import com.twinfang.sejongcampus.member.application.dto.response.SuspensionResponse;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 앱에서 보는 학생 한 명. 성적, 역량, 직접 적은 정보는 웹에서만 보므로 담지 않는다 */
public record AppMemberResponse(UUID id, String studentId, String name, String major, String grade, String enrollmentStatus,
    Instant joinedAt, List<SuspensionResponse> suspensions, String photoUrl) {

  public static AppMemberResponse of(AdminMemberResponse member) {
    return new AppMemberResponse(member.id(), member.studentId(), member.name(), member.major(), member.grade(),
        member.enrollmentStatus(), member.joinedAt(), member.suspensions(), member.photoUrl());
  }
}
