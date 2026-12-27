package com.twinfang.sejongcampus.shop.application.dto.response;

import java.util.UUID;

/** 저장한 가게를 카카오맵에서 다시 찾은 결과. FOUND일 때만 place가 있다 */
public record LiveShopResponse(UUID shopId, State state, LivePlaceResponse place) {

  /** MISSING은 찾았지만 그 가게가 없는 것이고, FAILED는 카카오의 답을 받지 못한 것이라 다시 물어볼 수 있다 */
  public enum State { FOUND, MISSING, FAILED }
}
