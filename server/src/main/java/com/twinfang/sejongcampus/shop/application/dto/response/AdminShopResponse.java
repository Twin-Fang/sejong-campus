package com.twinfang.sejongcampus.shop.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/** requested는 지금 추천받는 중인지다 */
public record AdminShopResponse(ShopResponse shop, boolean requested, String hiddenReason, int reviewCount, int openReports, Instant createdAt) {

  public record Person(UUID memberId, String studentId, String name) {
  }
}
