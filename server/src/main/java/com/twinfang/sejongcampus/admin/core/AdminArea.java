package com.twinfang.sejongcampus.admin.core;

import java.util.Arrays;
import java.util.Collection;
import java.util.EnumSet;
import java.util.Set;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 관리자에게 줄 수 있는 권한의 영역. 이름이 DB에 저장되므로 바꾸지 않는다 */
@Getter
@RequiredArgsConstructor
public enum AdminArea {
  REPORT("신고와 콘텐츠"),
  INQUIRY("문의"),
  MEMBER("회원"),
  PRIVATE_CONTENT("채팅과 질문 열람"),
  CLUB("동아리와 행사"),
  PROMOTION("공지와 홍보"),
  CREDIT("크레딧과 결제"),
  APP("앱 운영");

  private final String label;

  /** 배포하는 동안 다른 버전의 서버가 저장한 모르는 영역은 뺀다 */
  public static Set<AdminArea> parse(Collection<String> names) {
    Set<AdminArea> areas = EnumSet.noneOf(AdminArea.class);
    Arrays.stream(values()).filter(area -> names.contains(area.name())).forEach(areas::add);
    return areas;
  }
}
