package com.twinfang.sejongcampus.exam.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

@Getter
@RequiredArgsConstructor
public enum ExamRefundReason {
  BROKEN_FILE("파일이 열리지 않아요"),
  DIFFERENT("설명과 달라요"),
  POOR("내용이 부실해요"),
  // 이유를 직접 적는다
  OTHER("다른 이유예요");

  private final String label;
}
