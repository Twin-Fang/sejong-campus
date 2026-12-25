package com.twinfang.sejongcampus.todo.core;

/** 반복하는 할 일을 이 날만 지울지, 이 날부터 모두 지울지. 모두 지우면 중간에 고쳐 나뉜 뒤쪽도 지운다 */
public enum DeleteScope {
  DAY,
  FOLLOWING
}
