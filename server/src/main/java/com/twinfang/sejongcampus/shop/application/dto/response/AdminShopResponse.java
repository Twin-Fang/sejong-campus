package com.twinfang.sejongcampus.shop.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/** addedBy는 목록에 없던 가게를 넣은 학생이다. sourced는 공공데이터에서 온 가게인지다 */
public record AdminShopResponse(ShopResponse shop, boolean sourced, Person addedBy, String hiddenReason, int reviewCount, int openReports, Instant createdAt) {

  public record Person(UUID memberId, String studentId, String name) {
  }
}
