package com.twinfang.sejongcampus.showcase.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import java.time.LocalDate;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class ShowcaseAd extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private UUID showcaseId;

  @Column(nullable = false)
  private LocalDate startsOn;

  // 이 날까지 보인다
  @Column(nullable = false)
  private LocalDate endsOn;

  // 여러 요청이 함께 올리므로 쿼리로만 바꾼다
  @Column(nullable = false, updatable = false)
  private long impressionCount;

  @Column(nullable = false, updatable = false)
  private long clickCount;

  @Column(nullable = false, updatable = false)
  private String createdBy;

  public ShowcaseAd(UUID showcaseId, LocalDate startsOn, LocalDate endsOn, String createdBy) {
    this.showcaseId = showcaseId;
    this.createdBy = createdBy;
    changePeriod(startsOn, endsOn);
  }

  public void changePeriod(LocalDate startsOn, LocalDate endsOn) {
    this.startsOn = startsOn;
    this.endsOn = endsOn;
  }
}
