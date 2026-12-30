package com.twinfang.sejongcampus.admin.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 관리자가 학생의 활동을 거르는 종류. area가 있으면 회원 권한과 함께 그 권한도 있어야 본다 */
@Getter
@RequiredArgsConstructor
public enum MemberActivityKind {
  COMMUNITY(null), LIKE(null), MARKET(null), GATHER(null), CHAT(AdminArea.PRIVATE_CONTENT), REVIEW(null), EXAM(null), CLUB(null), SAVE(null),
  // 신고한 채팅과 질문의 내용이 들어 있다
  REPORT(AdminArea.PRIVATE_CONTENT), CREDIT(AdminArea.CREDIT), PAYMENT(AdminArea.CREDIT), QUESTION(AdminArea.PRIVATE_CONTENT);

  private final AdminArea area;
}
