package com.twinfang.sejongcampus.club.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** maxLength는 직접 쓰는 답의 길이다. 고르는 질문은 0이다 */
@Getter
@RequiredArgsConstructor
public enum RecruitQuestionKind {
  SHORT_TEXT(100), LONG_TEXT(1000), SINGLE_CHOICE(0), MULTIPLE_CHOICE(0);

  private final int maxLength;

  public boolean isChoice() {
    return maxLength == 0;
  }
}
