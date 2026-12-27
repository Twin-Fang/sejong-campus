package com.twinfang.sejongcampus.club.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 운영진의 권한. 뒤로 갈수록 할 수 있는 일이 많다 */
@Getter
@RequiredArgsConstructor
public enum ClubGrade {
  STAFF("운영진"), VICE_PRESIDENT("부회장"), PRESIDENT("회장");

  private final String label;
}
