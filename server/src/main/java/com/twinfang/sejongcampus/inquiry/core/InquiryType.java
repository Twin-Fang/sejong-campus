package com.twinfang.sejongcampus.inquiry.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

@Getter
@RequiredArgsConstructor
public enum InquiryType {
  QUESTION("문의"),
  BUG("오류 제보");

  private final String label;
}
