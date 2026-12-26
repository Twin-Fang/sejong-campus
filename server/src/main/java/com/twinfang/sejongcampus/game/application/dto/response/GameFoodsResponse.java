package com.twinfang.sejongcampus.game.application.dto.response;

import java.util.List;
import java.util.UUID;

/** 학생에게 보이는 음식과, 보이는 음식이 있는 종류. tone은 종류마다 다른 색의 번호다 */
public record GameFoodsResponse(List<Category> categories, List<Food> foods) {

  public record Category(UUID id, String name, int tone) {
  }

  /** imageUrl이 있으면 그 그림을, 없으면 art의 그림을, 둘 다 없으면 종류의 색으로 뚜껑 덮은 접시를 보인다 */
  public record Food(UUID id, UUID categoryId, String name, String art, String imageUrl) {
  }
}
