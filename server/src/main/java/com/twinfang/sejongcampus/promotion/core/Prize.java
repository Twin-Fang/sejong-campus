package com.twinfang.sejongcampus.promotion.core;

import java.time.LocalDate;
import java.util.UUID;

/** usePlace와 useUntil은 기프티콘을 쓸 수 있는 곳과 마지막 날이다. uploaded는 올려 둔 기프티콘의 수다 */
public record Prize(UUID id, UUID promotionId, String name, int quantity, int price, PrizeDelivery delivery, String usePlace,
    LocalDate useUntil, int uploaded) {

  /** 실제로 줄 수 있는 수. 선착순은 누르는 즉시 주므로 올려 둔 기프티콘까지만 준다 */
  public int available(PromotionKind kind) {
    return kind == PromotionKind.FIRST_COME && delivery == PrizeDelivery.GIFTICON ? Math.min(quantity, uploaded) : quantity;
  }
}
