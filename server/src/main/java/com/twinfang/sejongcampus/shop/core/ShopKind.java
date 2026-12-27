package com.twinfang.sejongcampus.shop.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 술집은 학생이 골라야 보인다 */
@Getter
@RequiredArgsConstructor
public enum ShopKind {
  MEAL("밥집"),
  CAFE("카페"),
  BAR("술집"),
  ETC("그 밖");

  private final String label;
}
