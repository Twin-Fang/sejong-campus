package com.twinfang.sejongcampus.admin.application.dto.response;

import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse;
import com.twinfang.sejongcampus.competency.application.dto.response.CompetencyResponse;
import com.twinfang.sejongcampus.member.application.dto.response.SuspensionResponse;
import com.twinfang.sejongcampus.member.core.Language;
import com.twinfang.sejongcampus.member.core.SecondMajor;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.core.Interest;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record AdminMemberResponse(UUID id, String studentId, String name, String major, String grade,
    String enrollmentStatus, Instant joinedAt, List<String> interests, String careerGoal, BigDecimal gpa,
    Language language, SecondMajor secondMajor, int remainingToday, AcademicResponse academic,
    CompetencyResponse competency, List<AdminMemberNoticeResponse> saves, List<AdminMemberNoticeResponse> views,
    List<SuspensionResponse> suspensions) {

  public static AdminMemberResponse of(Member member, int remainingToday, AcademicResponse academic,
      CompetencyResponse competency, List<AdminMemberNoticeResponse> saves, List<AdminMemberNoticeResponse> views,
      List<SuspensionResponse> suspensions) {
    return new AdminMemberResponse(member.getId(), member.getStudentId(), member.getName(), member.getMajor(),
        member.getGrade(), member.getEnrollmentStatus(), member.getConsentedAt(),
        member.getInterests().stream().map(Interest::getLabel).toList(), member.getCareerGoal(), member.getGpa(),
        member.getLanguage(), member.getSecondMajor(), remainingToday, academic, competency, saves, views, suspensions);
  }
}
