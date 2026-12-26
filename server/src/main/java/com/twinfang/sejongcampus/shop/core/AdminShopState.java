package com.twinfang.sejongcampus.shop.core;

/** 관리자가 가게를 거르는 상태. LISTED는 추천 맛집, REQUESTED는 추천받는 중, UNLISTED는 추천을 채우지 못했거나 그만둔 가게다 */
public enum AdminShopState {
  LISTED, REQUESTED, UNLISTED, DEAL, REPORTED, HIDDEN
}
