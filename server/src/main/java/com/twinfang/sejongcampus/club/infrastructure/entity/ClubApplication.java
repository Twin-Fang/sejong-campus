package com.twinfang.sejongcampus.club.infrastructure.entity;

import com.twinfang.sejongcampus.club.application.dto.request.ClubApplicationRequest;
import com.twinfang.sejongcampus.club.core.ClubApplicationStatus;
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

  @Column(nullable = false)
  private String role;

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
    this.role = request.role();
    this.evidence = request.evidence();
  }

  public void handle(ClubApplicationStatus status, String rejectReason, String adminName) {
    this.status = status;
    this.rejectReason = status == ClubApplicationStatus.REJECTED ? rejectReason : null;
    this.handledAt = Instant.now();
    this.handledBy = adminName;
  }
}
