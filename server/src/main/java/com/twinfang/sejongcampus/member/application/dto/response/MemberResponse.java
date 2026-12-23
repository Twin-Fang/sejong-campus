package com.twinfang.sejongcampus.member.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.member.core.Introduction;
import com.twinfang.sejongcampus.member.core.Language;
import com.twinfang.sejongcampus.member.core.SecondMajor;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.util.List;
import java.util.UUID;

public record MemberResponse(
    UUID id, String name, String major, String grade, String enrollmentStatus, String role,
    List<InterestResponse> interests, String careerGoal, OffsetDateTime sessionExpiresAt, int remainingToday,
    BigDecimal gpa, Language language, SecondMajor secondMajor, boolean communityConsented,
    Introduction introduction, String admissionYear) {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  public record InterestResponse(Interest code, String label) {
  }

  public static MemberResponse of(Member member, Instant sessionExpiresAt, int remainingToday) {
    return new MemberResponse(member.getId(), member.getName(), member.getMajor(), member.getGrade(),
        member.getEnrollmentStatus(), "STUDENT",
        member.getInterests().stream().map(interest -> new InterestResponse(interest, interest.getLabel())).toList(),
        member.getCareerGoal(), sessionExpiresAt.atZone(SEOUL).toOffsetDateTime(), remainingToday,
        member.getGpa(), member.getLanguage(), member.getSecondMajor(),
        member.getCommunityConsentedAt() != null, member.getIntroduction(),
        member.getStudentId().substring(0, 2));
  }
}
