package com.twinfang.sejongcampus.game.application.dto.response;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 숨긴 음식과 음식이 없는 종류까지 모두 준다 */
public record AdminFoodsResponse(List<GameFoodsResponse.Category> categories, List<Food> foods) {

  public record Food(UUID id, UUID categoryId, String name, String art, String imageUrl, boolean hidden, Instant updatedAt) {
  }
}
