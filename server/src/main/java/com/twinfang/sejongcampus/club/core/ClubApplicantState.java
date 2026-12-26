package com.twinfang.sejongcampus.club.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 신청한 사람의 지금. LEFT는 동아리에서 나갔고, CANCELED는 신청을 취소해 참가비 기록만 있고, WITHDRAWN은 탈퇴해 이름과 참가비 기록만 있다 */
@Getter
@RequiredArgsConstructor
public enum ClubApplicantState {
  ACTIVE("신청했어요"), LEFT("동아리에서 나갔어요"), CANCELED("신청을 취소했어요"), WITHDRAWN("탈퇴했어요");

  private final String label;
}
