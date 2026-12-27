package com.twinfang.sejongcampus.promotion.application.dto.response;

import com.twinfang.sejongcampus.promotion.core.PrizeDelivery;
import com.twinfang.sejongcampus.promotion.core.Promotion;
import com.twinfang.sejongcampus.promotion.core.PromotionKind;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository.WinnerRow;
import java.time.Instant;

/**
 * 나의 참여. appliedAt은 추첨에 응모한 때, number는 선착순에서 받은 순서다. wonAt부터는 당첨됐을 때만 있다.
 * claimedAt은 기프티콘을 받았거나 받을 곳을 알려 준 때, claimBy는 받는 기한이다
 */
public record MyPromotionResponse(PromotionResult state, Instant appliedAt, Integer number, Instant wonAt, String prizeName,
    PrizeDelivery delivery, Instant claimBy, Instant claimedAt, Instant sentAt) {

  public enum PromotionResult {
    /** 응모했고 발표 전이다 */
    APPLIED,
    WON,
    LOST,
    /** 당첨이 취소됐다 */
    CANCELED,
    /** 당첨됐지만 받는 기한이 지났다 */
    CLAIM_ENDED
  }

  /** 응모하지도 받지도 않았으면 null이다 */
  public static MyPromotionResponse of(Promotion promotion, Instant appliedAt, WinnerRow winner, Instant now) {
    if (winner != null) {
      PromotionResult state = winner.canceledAt() != null ? PromotionResult.CANCELED
          : winner.claimedAt() == null && !now.isBefore(winner.claimBy()) ? PromotionResult.CLAIM_ENDED : PromotionResult.WON;
      return new MyPromotionResponse(state, appliedAt, promotion.kind() == PromotionKind.FIRST_COME ? winner.number() : null, winner.wonAt(),
          winner.prizeName(), winner.delivery(), winner.claimBy(), winner.claimedAt(), winner.sentAt());
    }
    return appliedAt == null ? null : new MyPromotionResponse(promotion.drawnAt() == null ? PromotionResult.APPLIED : PromotionResult.LOST,
        appliedAt, null, null, null, null, null, null, null);
  }
}
