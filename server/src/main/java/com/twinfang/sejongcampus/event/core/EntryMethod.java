package com.twinfang.sejongcampus.event.core;

import java.util.List;

/**
 * 받을 사람을 정하는 방식. 신청을 받는 일은 모든 방식이 같고, 정하는 일만 여기서 나뉜다.
 * 새 방식은 이 인터페이스를 구현한 컴포넌트 하나를 더하면 된다. code는 DB와 앱에 남으므로 바꾸지 않는다
 */
public interface EntryMethod {

  String code();

  String label();

  /** 신청하는 순간 신청한 순서로 정하는지. 거짓이면 마감한 뒤 arrange로 정한다 */
  boolean immediate();

  /** 신청한 순서로 받은 목록을 뽑힌 순서로 바꾼다. 한 번만 부르고 결과를 저장한다 */
  <T> List<T> arrange(List<T> entries);
}
