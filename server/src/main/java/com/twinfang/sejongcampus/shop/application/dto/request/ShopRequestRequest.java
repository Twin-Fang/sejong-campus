package com.twinfang.sejongcampus.shop.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;

/** 추천 맛집으로 등록해 달라는 요청. review의 shopId는 보지 않는다 */
public record ShopRequestRequest(@NotNull @Valid PlaceRequest place, @NotNull @Valid ShopReviewRequest review) {
}
