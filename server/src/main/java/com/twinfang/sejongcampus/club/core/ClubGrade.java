package com.twinfang.sejongcampus.club.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 운영진의 권한. 뒤로 갈수록 할 수 있는 일이 많다 */
@Getter
@RequiredArgsConstructor
public enum ClubGrade {
  STAFF("운영진"), VICE_PRESIDENT("부회장"), PRESIDENT("회장");

  private final String label;

  /** 신청할 때 적은 맡은 일로 정한다. 회장은 한 명이라 이미 있으면 부회장이 된다 */
  public static ClubGrade of(String role, boolean hasPresident) {
    if (!role.contains(PRESIDENT.label)) {
      return STAFF;
    }
    return hasPresident || role.contains(VICE_PRESIDENT.label) ? VICE_PRESIDENT : PRESIDENT;
  }
}
