package com.twinfang.sejongcampus.shop.application.dto.response;

import java.util.List;

/** 합친 가게를 부르면 남긴 가게를 준다. menus는 학생이 추천한 메뉴를 많이 추천한 것부터 준다 */
public record ShopDetailResponse(ShopResponse shop, boolean again, boolean saved, List<String> menus, List<ShopDealResponse> deals) {
}
