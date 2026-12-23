package com.twinfang.sejongcampus.academic.infrastructure.entity;

import com.twinfang.sejongcampus.academic.core.AcademicData;
import com.twinfang.sejongcampus.academic.core.GraduationPlan;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

// 행이 있으면 동의한 회원이고, 아직 받지 못했으면 data가 비어 있다
@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AcademicRecord {

  @Id
  private UUID memberId;

  @Column(nullable = false, updatable = false)
  private Instant consentedAt;

  @JdbcTypeCode(SqlTypes.JSON)
  private AcademicData data;

  private Instant fetchedAt;

  @JdbcTypeCode(SqlTypes.JSON)
  private GraduationPlan plan;

  public AcademicRecord(UUID memberId) {
    this.memberId = memberId;
    this.consentedAt = Instant.now();
  }

  public void updatePlan(GraduationPlan plan) {
    this.plan = plan;
  }

  public void update(AcademicData data) {
    this.data = data;
    this.fetchedAt = Instant.now();
  }
}
