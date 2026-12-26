package com.twinfang.sejongcampus.promotion.core;

import com.twinfang.sejongcampus.event.core.EntryTarget;
import java.time.Instant;
import java.util.UUID;

/**
 * 경품 이벤트 하나. applicantCount는 추첨이면 뽑을 때 있던 응모자, 선착순이면 누른 학생 수다.
 * stock은 줄 수 있는 경품의 수다. 선착순은 올려 둔 기프티콘보다 많이 줄 수 없다
 */
public record Promotion(UUID id, PromotionKind kind, String title, String description, PromotionCondition condition, Instant startsAt,
    Instant endsAt, Instant announceAt, Instant claimBy, Instant stoppedAt, Instant drawnAt, Instant soldOutAt, int applicantCount,
    Instant createdAt, int stock) implements EntryTarget {

  public boolean started(Instant now) {
    return !now.isBefore(startsAt);
  }

  public boolean soldOut(Instant now) {
    return kind == PromotionKind.FIRST_COME && (soldOutAt != null || (started(now) && stock == 0));
  }

  public PromotionStage stage(Instant now) {
    if (stoppedAt != null || !now.isBefore(endsAt) || soldOut(now)) {
      return PromotionStage.ENDED;
    }
    return started(now) ? PromotionStage.NOW : PromotionStage.SOON;
  }

  /** 조건은 이때부터 한 것만 센다. 선착순은 여는 순간 바로 눌러야 해서 이벤트를 올린 때부터 센다 */
  public Instant conditionSince() {
    return kind == PromotionKind.FIRST_COME ? createdAt : startsAt;
  }

  @Override
  public Instant closesAt() {
    return endsAt;
  }

  @Override
  public String conditionKey() {
    return condition.name();
  }

  @Override
  public int lastNumber() {
    return kind == PromotionKind.FIRST_COME ? applicantCount : 0;
  }
}
