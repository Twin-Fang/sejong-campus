package com.twinfang.sejongcampus.shop.application.dto.response;

import java.util.List;
import java.util.UUID;

/** menus는 학생이 추천한 메뉴를 많이 추천한 것부터 준다. requestId는 추천받는 중인 요청이고 없으면 null이다 */
public record ShopDetailResponse(ShopResponse shop, boolean again, boolean saved, List<String> menus, List<ShopDealResponse> deals, UUID requestId) {
}
