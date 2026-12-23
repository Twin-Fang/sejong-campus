package com.twinfang.sejongcampus.recommend.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import com.twinfang.sejongcampus.member.core.Interest;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

// 전공과 진로가 같은 학생이 그날 함께 쓰는 추천
@Getter
@Entity
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class ExternalRecommendation extends BaseEntity {

  public record Pick(UUID noticeId, String reason) {
  }

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, updatable = false)
  private Interest category;

  @Column(updatable = false, columnDefinition = "text")
  private String major;

  @Column(nullable = false, updatable = false, columnDefinition = "text")
  private String careerGoal;

  @Column(nullable = false, updatable = false)
  private LocalDate recommendedOn;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false, updatable = false)
  private List<Pick> picks;

  public ExternalRecommendation(Interest category, String major, String careerGoal, LocalDate recommendedOn, List<Pick> picks) {
    this.category = category;
    this.major = major;
    this.careerGoal = careerGoal;
    this.recommendedOn = recommendedOn;
    this.picks = picks;
  }
}
