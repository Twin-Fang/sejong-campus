package com.twinfang.sejongcampus.credit.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

@Getter
@RequiredArgsConstructor
public enum CreditHistoryType {

  SIGNUP("가입 크레딧"),
  DAILY("일일 보상"),
  QUESTION("AI 질문"),
  QUESTION_REFUND("AI 질문 돌려받음"),
  ADMIN("운영자 조정");

  private final String label;
}
