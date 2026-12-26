package com.twinfang.sejongcampus.shop.application.dto.response;

import com.twinfang.sejongcampus.shop.core.ShopKind;
import java.time.LocalTime;
import java.util.UUID;

/**
 * 가게 하나. 위치는 공공데이터에서 온 가게에만 있고, 여는 시각과 open은 관리자가 시각을 적은 가게에만 있다.
 * deal은 지금 하는 제휴의 내용이고 없으면 null이다. closed는 새 공공데이터에서 빠져 문을 닫은 것으로 보이는 가게다
 */
public record ShopResponse(UUID id, String name, ShopKind kind, UUID areaId, String area, String address, Double latitude, Double longitude,
    LocalTime opensAt, LocalTime closesAt, Boolean open, boolean ad, boolean closed, int againCount, String deal) {
}
