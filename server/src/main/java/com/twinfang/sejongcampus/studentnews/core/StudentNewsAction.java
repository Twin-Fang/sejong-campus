package com.twinfang.sejongcampus.studentnews.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 관리자가 하는 일. 이름은 관리 기록의 종류(STUDENT_NEWS_ 뒤)와 같다 */
@Getter
@RequiredArgsConstructor
public enum StudentNewsAction {
  APPROVE(false), REJECT(true), TAKE_DOWN(true), RESTORE(false), DELETE(true), PURGE(true), REPORT_DISMISS(false);

  private final boolean reasoned;
}
