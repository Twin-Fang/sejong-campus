package com.twinfang.sejongcampus.shop.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;

/** 가게를 고친다. place가 지금과 다르면 카카오 장소를 다시 연결한다 */
public record AdminShopRequest(@NotNull @Valid PlaceRequest place, boolean ad) {
}
