package com.twinfang.sejongcampus.official.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 공식 계정을 가진 단체의 종류. label은 학생에게 보이는 이름이다. CLUB은 동아리라 관리자가 만들 때 고르지 않는다 */
@Getter
@RequiredArgsConstructor
public enum OfficialKind {
  COUNCIL("학생회"), COLLEGE("학생회"), DEPARTMENT("학생회"), OTHER("단체"), CLUB("동아리");

  private final String label;
}
