package com.twinfang.sejongcampus.credit.application.dto.response;

import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.util.UUID;

public record CreditMemberResponse(UUID id, String studentId, String name, String major) {

  public static CreditMemberResponse from(Member member) {
    return new CreditMemberResponse(member.getId(), member.getStudentId(), member.getName(), member.getMajor());
  }
}
