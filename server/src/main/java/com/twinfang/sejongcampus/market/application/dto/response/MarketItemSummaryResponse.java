package com.twinfang.sejongcampus.market.application.dto.response;

import com.twinfang.sejongcampus.market.core.BookCondition;
import com.twinfang.sejongcampus.market.core.SaleStatus;
import java.time.Instant;
import java.util.UUID;

// 사진이 없으면 imageUrl이 null이다
public record MarketItemSummaryResponse(UUID id, String title, String course, int price, BookCondition condition, String place,
    SaleStatus status, String author, int commentCount, Instant createdAt, String imageUrl) {

  public MarketItemSummaryResponse withImageUrl(String url) {
    return new MarketItemSummaryResponse(id, title, course, price, condition, place, status, author, commentCount, createdAt, url);
  }
}
