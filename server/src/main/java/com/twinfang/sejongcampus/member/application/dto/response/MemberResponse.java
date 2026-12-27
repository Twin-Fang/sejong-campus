package com.twinfang.sejongcampus.member.application.dto.response;

import com.twinfang.sejongcampus.credit.core.CreditStatus;
import com.twinfang.sejongcampus.member.core.AdmissionYear;
import com.twinfang.sejongcampus.member.core.Avatar;
import com.twinfang.sejongcampus.member.core.HomeLayout;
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

// appAdmin은 앱에 관리 메뉴를 보일지다. 권한은 관리 API가 요청마다 따로 확인한다
// remainingToday는 지금 크레딧으로 할 수 있는 질문 수다. 이름은 이미 나간 앱이 읽어서 그대로 둔다
public record MemberResponse(
    UUID id, String name, String major, String grade, String enrollmentStatus, String role,
    List<InterestResponse> interests, String careerGoal, OffsetDateTime sessionExpiresAt, int remainingToday,
    int credit, int dailyReward,
    BigDecimal gpa, Language language, SecondMajor secondMajor, boolean communityConsented,
    Introduction introduction, Avatar avatar, String admissionYear, boolean profileHidden,
    HomeLayout homeLayout, boolean searchable, boolean appAdmin) {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  public record InterestResponse(Interest code, String label) {
  }

  public static MemberResponse of(Member member, Instant sessionExpiresAt, CreditStatus credit, boolean appAdmin) {
    return new MemberResponse(member.getId(), member.getName(), member.getMajor(), member.getGrade(),
        member.getEnrollmentStatus(), "STUDENT",
        member.getInterests().stream().map(interest -> new InterestResponse(interest, interest.getLabel())).toList(),
        member.getCareerGoal(), sessionExpiresAt.atZone(SEOUL).toOffsetDateTime(), credit.questions(),
        credit.balance(), credit.dailyReward(),
        member.getGpa(), member.getLanguage(), member.getSecondMajor(),
        member.getCommunityConsentedAt() != null, member.getIntroduction(), member.getAvatar(),
        AdmissionYear.of(member.getStudentId()), member.isProfileHidden(), member.getHomeLayout(),
        member.isSearchable(), appAdmin);
  }
}
