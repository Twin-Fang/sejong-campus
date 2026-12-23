package com.twinfang.sejongcampus.credit.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

@Getter
@RequiredArgsConstructor
public enum CreditHistoryType {

  SIGNUP("가입 크레딧"),
  ADMIN("운영자 조정");

  private final String label;
}
