package com.twinfang.sejongcampus.club.infrastructure.entity;

import com.twinfang.sejongcampus.club.application.dto.request.ClubApplicationRequest;
import com.twinfang.sejongcampus.club.core.ClubApplicationStatus;
import com.twinfang.sejongcampus.club.core.ClubGrade;
import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class ClubApplication extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private UUID clubId;

  @Column(nullable = false, updatable = false)
  private UUID memberId;

  // 권한의 이름. 권한을 고르기 전에 낸 신청은 직접 적은 글이고 grade가 비어 있다
  @Column(nullable = false)
  private String role;

  @Enumerated(EnumType.STRING)
  private ClubGrade grade;

  @Column(nullable = false)
  private String evidence;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private ClubApplicationStatus status = ClubApplicationStatus.PENDING;

  private String rejectReason;

  private Instant handledAt;

  private String handledBy;

  public ClubApplication(UUID memberId, ClubApplicationRequest request) {
    this.memberId = memberId;
    this.clubId = request.clubId();
    if (request.grade() == null) {
      this.role = request.role();
    } else {
      changeGrade(request.grade());
    }
    this.evidence = request.evidence();
  }

  /** 승인하면 준 권한을 남긴다 */
  public void approve(ClubGrade grade, String adminName) {
    changeGrade(grade);
    handle(ClubApplicationStatus.APPROVED, null, adminName);
  }

  public void reject(String reason, String adminName) {
    handle(ClubApplicationStatus.REJECTED, reason, adminName);
  }

  private void changeGrade(ClubGrade grade) {
    this.grade = grade;
    this.role = grade.getLabel();
  }

  private void handle(ClubApplicationStatus status, String rejectReason, String adminName) {
    this.status = status;
    this.rejectReason = rejectReason;
    this.handledAt = Instant.now();
    this.handledBy = adminName;
  }
}
