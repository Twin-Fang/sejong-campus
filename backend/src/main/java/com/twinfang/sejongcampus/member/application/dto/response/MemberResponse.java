package com.twinfang.sejongcampus.member.application.dto.response;

import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.util.List;

public record MemberResponse(
    String studentId, String name, String department, String grade, List<String> interests) {

  public static MemberResponse from(Member member) {
    return new MemberResponse(member.getStudentId(), member.getName(), member.getDepartment(),
        member.getGrade(), member.getInterests());
  }
}
