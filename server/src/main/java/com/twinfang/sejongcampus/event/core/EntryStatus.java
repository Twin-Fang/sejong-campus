package com.twinfang.sejongcampus.event.core;

/** 저장하는 신청의 상태 */
public enum EntryStatus {
  /** 아직 정하지 않았거나 다음 순번이다. 정하기 전이면 rank가 비어 있다 */
  WAITING,
  WON,
  RECEIVED,
  CANCELED,
  /** 늦어서 다음 순번에게 넘어갔다 */
  MISSED,
  /** 정지된 학생이라 뺐다 */
  EXCLUDED
}
