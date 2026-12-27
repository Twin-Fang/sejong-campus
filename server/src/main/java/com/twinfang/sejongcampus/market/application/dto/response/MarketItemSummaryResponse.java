package com.twinfang.sejongcampus.market.application.dto.response;

import com.twinfang.sejongcampus.market.core.BookCondition;
import com.twinfang.sejongcampus.market.core.ItemCategory;
import com.twinfang.sejongcampus.market.core.MarketType;
import com.twinfang.sejongcampus.market.core.SaleStatus;
import java.time.Instant;
import java.util.UUID;

/**
 * 사진이 없으면 imageUrl이 null이다. imageUrl까지는 먼저 설치한 앱이 읽으므로 이름, 타입, 값의 종류를 바꾸지 않는다.
 * condition은 중고거래에만 뜻이 있고 새 제품은 brandNew로 안다. participantCount는 인원을 정하는 종류면 글쓴이까지 센 수, 심부름이면 지원한 학생 수다.
 * joined와 selected는 읽는 학생이 참여했는지, 심부름을 맡았는지다. liked는 읽는 학생이 관심을 눌렀는지, chatCount는 학생이 한 번이라도 말한 방의 수다.
 */
public record MarketItemSummaryResponse(UUID id, String title, String course, int price, BookCondition condition, String place,
    SaleStatus status, String author, int commentCount, Instant createdAt, String imageUrl,
    MarketType type, ItemCategory category, boolean brandNew, String linkUrl, Integer capacity, int participantCount,
    Instant deadline, boolean closed, boolean joined, boolean selected, int likeCount, boolean liked, int chatCount) {

  public MarketItemSummaryResponse withImageUrl(String url) {
    return new MarketItemSummaryResponse(id, title, course, price, condition, place, status, author, commentCount, createdAt, url,
        type, category, brandNew, linkUrl, capacity, participantCount, deadline, closed, joined, selected, likeCount, liked, chatCount);
  }
}
