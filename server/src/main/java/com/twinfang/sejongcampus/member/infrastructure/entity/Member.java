package com.twinfang.sejongcampus.member.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import com.twinfang.sejongcampus.competency.core.Competency;
import com.twinfang.sejongcampus.member.application.dto.request.ProfileRequest;
import com.twinfang.sejongcampus.member.core.Avatar;
import com.twinfang.sejongcampus.member.core.HomeLayout;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.member.core.Introduction;
import com.twinfang.sejongcampus.member.core.Language;
import com.twinfang.sejongcampus.member.core.PortalProfile;
import com.twinfang.sejongcampus.member.core.SecondMajor;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.stream.Stream;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Member extends BaseEntity {

  @Column(nullable = false, unique = true, updatable = false)
  private String studentId;

  @Column(nullable = false)
  private String name;

  private String major;

  private String grade;

  private String enrollmentStatus;

  // 비어 있으면 아직 동의하지 않은 회원이다
  private Instant consentedAt;

  // PostgreSQL varchar 배열로 저장된다
  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private List<Interest> interests = List.of();

  @Column(nullable = false)
  private String careerGoal = "";

  private BigDecimal gpa;

  @JdbcTypeCode(SqlTypes.JSON)
  private Language language;

  @JdbcTypeCode(SqlTypes.JSON)
  private SecondMajor secondMajor;

  @JdbcTypeCode(SqlTypes.JSON)
  private Competency competency;

  // 순위를 셀 때 쓰는 총점
  private Integer competencyTotal;

  private Instant competencyFetchedAt;

  // 비어 있으면 역량 점수를 받는 데 동의하지 않은 회원이다
  private Instant competencyConsentedAt;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private Avatar avatar = Avatar.GATE;

  // 올린 사진의 주소. 비어 있으면 캐릭터를 보인다
  private String photoUrl;

  // 비어 있으면 아직 프로필을 꾸미지 않은 회원이다
  @JdbcTypeCode(SqlTypes.JSON)
  private Introduction introduction;

  // 비어 있으면 아직 홈을 꾸미지 않은 회원이다
  @JdbcTypeCode(SqlTypes.JSON)
  private HomeLayout homeLayout;

  // 신고를 확인한 관리자가 가린 프로필이다. 본인이 공개해도 다른 학생에게 보이지 않는다
  @Column(nullable = false)
  private boolean profileHidden;

  // 다른 학생이 학번이나 이름으로 친구를 찾을 때 나오는지
  @Column(nullable = false)
  private boolean searchable = true;

  // 비어 있으면 아직 커뮤니티 이용에 동의하지 않은 회원이다
  private Instant communityConsentedAt;

  public Member(String studentId) {
    this.studentId = studentId;
  }

  public void updatePortalProfile(PortalProfile profile) {
    this.name = profile.name();
    this.major = profile.major();
    this.grade = profile.grade();
    this.enrollmentStatus = profile.enrollmentStatus();
  }

  public void consent(List<Interest> interests, String careerGoal) {
    this.consentedAt = Instant.now();
    this.interests = interests;
    this.careerGoal = careerGoal;
  }

  public void consentCompetency() {
    if (competencyConsentedAt == null) {
      competencyConsentedAt = Instant.now();
    }
  }

  public void consentCommunity() {
    if (communityConsentedAt == null) {
      communityConsentedAt = Instant.now();
    }
  }

  public void updateCompetency(Competency competency) {
    this.competency = competency;
    this.competencyTotal = competency.total();
    this.competencyFetchedAt = Instant.now();
  }

  public void addInterest(Interest interest) {
    if (!interests.contains(interest)) {
      interests = Stream.concat(interests.stream(), Stream.of(interest)).toList();
    }
  }

  public void removeInterest(Interest interest) {
    interests = interests.stream().filter(it -> it != interest).toList();
  }

  public void changeAvatar(Avatar avatar) {
    this.avatar = avatar;
  }

  public void changePhotoUrl(String photoUrl) {
    this.photoUrl = photoUrl;
  }

  public void updateIntroduction(Introduction introduction) {
    this.introduction = introduction;
  }

  public void updateHomeLayout(HomeLayout homeLayout) {
    this.homeLayout = homeLayout;
  }

  public void changeProfileHidden(boolean hidden) {
    this.profileHidden = hidden;
  }

  public void changeSearchable(boolean searchable) {
    this.searchable = searchable;
  }

  public void updateProfile(ProfileRequest profile) {
    if (profile.getGpa() != null) {
      gpa = profile.getGpa().orElse(null);
    }
    if (profile.getLanguage() != null) {
      language = profile.getLanguage().orElse(null);
    }
    if (profile.getSecondMajor() != null) {
      secondMajor = profile.getSecondMajor().orElse(null);
    }
    if (profile.getCareerGoal() != null) {
      careerGoal = profile.getCareerGoal().orElse("").strip();
    }
  }
}
