package com.twinfang.sejongcampus.shop.application.dto.response;

import com.twinfang.sejongcampus.shop.core.ShopMood;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * author는 고른 대로 가린 이름이다. 쓴 학생을 알 수 있는 다른 값은 주지 않는다. hiddenReason은 내 글을 관리자가 숨겼거나 그 글로 한 등록 요청을 내렸을 때만 있다.
 * requested면 추천받는 중인 요청에 쓴 글이라 고칠 수 없고, 지우면 요청도 그만둔다
 */
public record ShopReviewResponse(UUID id, String author, boolean anonymous, boolean mine, String content, String menu, List<ShopMood> moods, List<Photo> photos,
    Instant createdAt, String hiddenReason, boolean requested) {

  /** url은 로그인한 채로 부르는 API 주소다 */
  public record Photo(UUID id, String url) {
  }

  public ShopReviewResponse withPhotos(List<Photo> photos) {
    return new ShopReviewResponse(id, author, anonymous, mine, content, menu, moods, photos, createdAt, hiddenReason, requested);
  }
}
