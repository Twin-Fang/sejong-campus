package com.twinfang.sejongcampus.shop.application.dto.response;

import com.twinfang.sejongcampus.shop.core.ShopKind;
import java.util.UUID;

/**
 * 가게 하나. 이름, 주소, 위치는 저장하지 않으므로 화면이 query로 카카오맵에서 찾아 placeId가 같은 결과를 보인다. 찾지 못하면 query와 placeUrl을 보인다.
 * listed는 추천 맛집인지, deal은 지금 하는 제휴의 내용이고 없으면 null이다
 */
public record ShopResponse(UUID id, String placeId, String placeUrl, String query, ShopKind kind, UUID areaId, String area, boolean ad, boolean listed,
    int againCount, String deal) {
}
