package com.twinfang.sejongcampus.shop.infrastructure.repository;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 학생이 가게에 표시하는 것. 표의 모양이 같다 */
@Getter
@RequiredArgsConstructor
public enum ShopMark {
  AGAIN("shop_again"),
  SAVE("shop_save");

  private final String table;
}
