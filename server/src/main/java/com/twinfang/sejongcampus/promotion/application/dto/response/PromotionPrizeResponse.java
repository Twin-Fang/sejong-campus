package com.twinfang.sejongcampus.promotion.application.dto.response;

import com.twinfang.sejongcampus.promotion.core.Prize;
import com.twinfang.sejongcampus.promotion.core.PrizeDelivery;
import com.twinfang.sejongcampus.promotion.core.PromotionKind;

/** quantity는 실제로 줄 수 있는 수다. 선착순은 올려 둔 기프티콘까지만 준다 */
public record PromotionPrizeResponse(String name, int quantity, PrizeDelivery delivery) {

  public static PromotionPrizeResponse of(Prize prize, PromotionKind kind) {
    return new PromotionPrizeResponse(prize.name(), prize.available(kind), prize.delivery());
  }
}
