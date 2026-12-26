package com.twinfang.sejongcampus.shop.core;

/** 관리자가 가게를 거르는 상태. ADDED는 공공데이터에 없어 사람이 넣은 가게, CLOSED는 새 공공데이터에서 빠진 가게다 */
public enum AdminShopState {
  DEAL, REPORTED, ADDED, CLOSED, HIDDEN
}
