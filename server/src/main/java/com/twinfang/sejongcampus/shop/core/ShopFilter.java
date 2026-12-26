package com.twinfang.sejongcampus.shop.core;

import java.util.UUID;

/** 가게를 찾는 조건. 비어 있는 것은 거르지 않는다. kind가 비어 있으면 bars일 때만 술집을 함께 준다. bounds는 남, 서, 북, 동이다 */
public record ShopFilter(String query, UUID areaId, ShopKind kind, boolean bars, boolean dealOnly, boolean openNow, boolean savedOnly, double[] bounds) {
}
