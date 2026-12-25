package com.twinfang.sejongcampus.market.core;

/** 관리자가 글을 거르는 상태. 숨긴 글은 마감됐어도 HIDDEN이고, 지운 글은 늘 DELETED다 */
public enum AdminMarketState {
  OPEN, CLOSED, HIDDEN, DELETED
}
