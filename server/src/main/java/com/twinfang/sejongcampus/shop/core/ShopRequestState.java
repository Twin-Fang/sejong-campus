package com.twinfang.sejongcampus.shop.core;

/** 등록 요청의 상태. ENDED는 시간 안에 추천을 채우지 못한 것, CLOSED는 학생이 그만뒀거나 관리자가 내린 것이다 */
public enum ShopRequestState {
  OPEN, LISTED, ENDED, CLOSED
}
