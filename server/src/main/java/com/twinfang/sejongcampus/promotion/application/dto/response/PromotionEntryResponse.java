package com.twinfang.sejongcampus.promotion.application.dto.response;

import java.time.Instant;

/** 응모하거나 누른 결과. state가 SOLD_OUT이면 모두 나간 뒤에 닿은 것이다. number는 선착순에서 받은 순서다 */
public record PromotionEntryResponse(Instant serverTime, EntryResult state, Integer number) {

  public enum EntryResult {
    APPLIED, WON, SOLD_OUT
  }
}
