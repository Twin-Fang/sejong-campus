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
  REVIEW("강의평 작성"),
  REVIEW_DELETED("강의평 삭제"),
  LIKE("좋아요 받음"),
  EXAM_UPLOAD("족보 올리기"),
  EXAM_LIKE("족보 좋아요 받음"),
  EXAM_PURCHASE("족보 구매"),
  EXAM_SALE("족보 판매"),
  EXAM_REFUND("족보 환불"),
  EXAM_TAKE_BACK("족보 크레딧 회수"),
  CHARGE("크레딧 충전"),
  CHARGE_REFUND("충전 환불"),
  MISSION("미션 보상"),
  STREAK("연속 출석"),
  EVENT("이벤트 보상"),
  INVITE("친구 초대"),
  INVITE_TAKE_BACK("친구 초대 회수"),
  ADMIN("크레딧 조정");

  private final String label;
}
