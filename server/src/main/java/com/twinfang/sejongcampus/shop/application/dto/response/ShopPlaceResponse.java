package com.twinfang.sejongcampus.shop.application.dto.response;

import com.twinfang.sejongcampus.shop.core.ShopKind;
import java.util.UUID;

/** 이미 있는 장소. 볼 수 있는 가게면 shopId가, 추천받는 중이면 requestId가 있다. listed는 추천 맛집인지다 */
public record ShopPlaceResponse(String placeId, UUID shopId, boolean listed, UUID requestId, ShopKind kind, UUID areaId) {
}
