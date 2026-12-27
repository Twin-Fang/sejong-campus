package com.twinfang.sejongcampus.club.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 참가비를 냈는지. UNPAID는 확인할 캡처가 없고, WAITING은 캡처를 올려 운영진의 확인을 기다리고, AGAIN은 캡처를 다시 기다린다 */
@Getter
@RequiredArgsConstructor
public enum ClubPaymentStatus {
  UNPAID("내지 않음"), WAITING("확인 전"), AGAIN("다시 기다려요"), PAID("냈어요");

  private final String label;
}
