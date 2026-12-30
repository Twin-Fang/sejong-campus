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
// gpa는 직전 학기 평점이다. 본인이 고친 값이 먼저이고, 없으면 학교에서 받은 값이며 이때 gpaFromSchool이 참이다
// remainingToday는 무료 질문과 지금 크레딧으로 할 수 있는 질문 수이고, freeQuestions는 그 가운데 오늘 남은 무료 질문 수다. 이름은 이미 나간 앱이 읽어서 그대로 둔다
public record MemberResponse(
    UUID id, String name, String major, String grade, String enrollmentStatus, String role,
    List<InterestResponse> interests, String careerGoal, OffsetDateTime sessionExpiresAt, int remainingToday,
    int credit, int dailyReward,
    BigDecimal gpa, Language language, SecondMajor secondMajor, boolean communityConsented,
    Introduction introduction, Avatar avatar, String photoUrl, String admissionYear, boolean profileHidden,
    HomeLayout homeLayout, boolean searchable, boolean appAdmin, boolean gpaFromSchool, int freeQuestions) {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  public record InterestResponse(Interest code, String label) {
  }

  public static MemberResponse of(Member member, Instant sessionExpiresAt, CreditStatus credit, boolean appAdmin, BigDecimal schoolGpa) {
    boolean gpaFromSchool = member.getGpa() == null && schoolGpa != null;
    return new MemberResponse(member.getId(), member.getName(), member.getMajor(), member.getGrade(),
        member.getEnrollmentStatus(), "STUDENT",
        member.getInterests().stream().map(interest -> new InterestResponse(interest, interest.getLabel())).toList(),
        member.getCareerGoal(), sessionExpiresAt.atZone(SEOUL).toOffsetDateTime(), credit.questions(),
        credit.balance(), credit.dailyReward(),
        gpaFromSchool ? schoolGpa : member.getGpa(), member.getLanguage(), member.getSecondMajor(),
        member.getCommunityConsentedAt() != null, member.getIntroduction(), member.getAvatar(), member.getPhotoUrl(),
        AdmissionYear.of(member.getStudentId()), member.isProfileHidden(), member.getHomeLayout(),
        member.isSearchable(), appAdmin, gpaFromSchool, credit.freeQuestions());
  }
}
