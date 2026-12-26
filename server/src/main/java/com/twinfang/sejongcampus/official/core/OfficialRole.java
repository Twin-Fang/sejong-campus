package com.twinfang.sejongcampus.official.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 단체에서 맡은 역할. 모두 단체의 이름으로 올릴 수 있다. 앞의 셋은 동아리의 권한 그대로다 */
@Getter
@RequiredArgsConstructor
public enum OfficialRole {
  PRESIDENT("회장"), VICE_PRESIDENT("부회장"), STAFF("운영진"), LEADER("대표"), OPERATOR("운영자");

  private final String label;
}
