package com.twinfang.sejongcampus.club.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** maxLength는 직접 쓰는 답의 길이다. 나머지는 0이다. PHOTO는 행사의 참석 신청서에만 쓰고 답은 파일의 id다 */
@Getter
@RequiredArgsConstructor
public enum RecruitQuestionKind {
  SHORT_TEXT(100), LONG_TEXT(1000), SINGLE_CHOICE(0), MULTIPLE_CHOICE(0), PHOTO(0);

  private final int maxLength;

  public boolean isChoice() {
    return this == SINGLE_CHOICE || this == MULTIPLE_CHOICE;
  }
}
