package com.twinfang.sejongcampus.shop.application.dto.response;

import com.twinfang.sejongcampus.shop.infrastructure.client.KakaoLocalClient.Found;

/** 카카오맵에서 방금 찾은 가게. 저장하지 않고 이 답에만 담는다 */
public record LivePlaceResponse(String placeId, String name, String address, double latitude, double longitude) {

  public static LivePlaceResponse of(Found found) {
    boolean road = found.road_address_name() != null && !found.road_address_name().isEmpty();
    return new LivePlaceResponse(found.id(), found.place_name(), road ? found.road_address_name() : found.address_name(), found.y(), found.x());
  }
}
