package com.twinfang.sejongcampus.member.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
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
    BigDecimal gpa, Language language, SecondMajor secondMajor) {

  // 질문 기능(#6)이 생기기 전까지는 하루 한도를 그대로 준다
  private static final int DAILY_QUESTION_LIMIT = 10;
  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  public record InterestResponse(Interest code, String label) {
  }

  public static MemberResponse of(Member member, Instant sessionExpiresAt) {
    return new MemberResponse(member.getId(), member.getName(), member.getMajor(), member.getGrade(),
        member.getEnrollmentStatus(), "STUDENT",
        member.getInterests().stream().map(interest -> new InterestResponse(interest, interest.getLabel())).toList(),
        member.getCareerGoal(), sessionExpiresAt.atZone(SEOUL).toOffsetDateTime(), DAILY_QUESTION_LIMIT,
        member.getGpa(), member.getLanguage(), member.getSecondMajor());
  }
}
