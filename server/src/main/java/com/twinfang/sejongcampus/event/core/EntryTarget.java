package com.twinfang.sejongcampus.event.core;

import java.time.Instant;
import java.util.UUID;

/** 누른 순서로 번호를 받는 것 하나. 행사 신청과 선착순 이벤트가 같은 순번 처리를 쓴다 */
public interface EntryTarget {

  UUID id();

  Instant closesAt();

  /** 조건이 바뀌면 전에 확인한 결과를 쓰지 않게 하는 값 */
  String conditionKey();

  /** 저장된 가장 큰 번호. Redis가 이보다 뒤처졌으면 옛 상태로 돌아간 것이다 */
  int lastNumber();
}
