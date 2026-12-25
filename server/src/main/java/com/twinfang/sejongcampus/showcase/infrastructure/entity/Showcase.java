package com.twinfang.sejongcampus.showcase.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import com.twinfang.sejongcampus.showcase.application.dto.request.ShowcaseRequest;
import com.twinfang.sejongcampus.showcase.core.ShowcaseCategory;
import com.twinfang.sejongcampus.showcase.core.ShowcaseStatus;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Version;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.SQLRestriction;

@SQLRestriction("deleted_at IS NULL")
@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Showcase extends BaseEntity {

  @Column(updatable = false)
  private UUID memberId;

  @Column(nullable = false)
  private String name;

  @Column(nullable = false)
  private String summary;

  @Column(nullable = false)
  private String description;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private ShowcaseCategory category;

  @Column(nullable = false)
  private String maker;

  private String webUrl;

  private String appUrl;

  @Column(nullable = false)
  private String color;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private ShowcaseStatus status;

  private String rejectReason;

  private Instant handledAt;

  private String handledBy;

  private Instant deletedAt;

  // 관리자가 본 뒤에 신청 내용이 바뀌면 승인되지 않게 한다
  @Version
  private long version;

  public Showcase(UUID memberId, ShowcaseRequest request) {
    this.memberId = memberId;
    update(request);
  }

  public void update(ShowcaseRequest request) {
    this.name = request.name();
    this.summary = request.summary();
    this.description = request.description();
    this.category = request.category();
    this.maker = request.maker();
    this.webUrl = request.webUrl();
    this.appUrl = request.appUrl();
    this.color = request.color();
    this.status = ShowcaseStatus.PENDING;
    this.rejectReason = null;
  }

  public void delete() {
    this.deletedAt = Instant.now();
  }

  public void handle(ShowcaseStatus status, String rejectReason, String adminName) {
    this.status = status;
    this.rejectReason = status == ShowcaseStatus.REJECTED ? rejectReason : null;
    this.handledAt = Instant.now();
    this.handledBy = adminName;
  }
}
