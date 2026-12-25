package com.twinfang.sejongcampus.club.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

@Getter
@RequiredArgsConstructor
public enum RecruitDecision {
  ACCEPTED("합격"), REJECTED("불합격");

  private final String label;
}
