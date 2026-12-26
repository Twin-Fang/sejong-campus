package com.twinfang.sejongcampus.event.core;

/** 화면에 보이는 신청의 상태. APPLIED는 신청했고 아직 정하지 않은 것이다 */
public enum EntryState {
  APPLIED, WAITING, WON, RECEIVED, CANCELED, MISSED, EXCLUDED;

  public static EntryState of(EntryStatus status, Integer rank) {
    return status == EntryStatus.WAITING && rank == null ? APPLIED : valueOf(status.name());
  }
}
