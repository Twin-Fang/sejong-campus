package com.twinfang.sejongcampus.admin.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 관리자가 학생의 활동을 거르는 종류. permission이 있으면 활동 보기 권한과 함께 그 권한도 있어야 본다 */
@Getter
@RequiredArgsConstructor
public enum MemberActivityKind {
  COMMUNITY(null), LIKE(null), MARKET(null), GATHER(null), CHAT(AdminPermission.CHAT_VIEW), REVIEW(null), EXAM(null), CLUB(null), SAVE(null),
  // 신고한 채팅과 질문의 내용이 들어 있다
  REPORT(AdminPermission.CHAT_VIEW), CREDIT(AdminPermission.CREDIT_VIEW), PAYMENT(AdminPermission.PAYMENT_VIEW), QUESTION(AdminPermission.QUESTION_VIEW);

  private final AdminPermission permission;
}
