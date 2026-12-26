package com.twinfang.sejongcampus.club.core;

/** 명부의 전화번호. 숫자만 저장하고 보일 때 붙임표를 넣는다 */
public final class ClubPhone {

  private ClubPhone() {
  }

  /** 붙임표와 띄어쓰기를 섞어 적어도 숫자만 남긴다 */
  public static String normalize(String text) {
    return text == null ? null : text.replaceAll("[\\s-]", "");
  }

  /** 010-1234-5678 꼴이라 엑셀에서도 글자로 남아 맨 앞의 0이 지워지지 않는다 */
  public static String format(String digits) {
    return digits == null ? null : digits.replaceFirst("(\\d{3})(\\d{3,4})(\\d{4})", "$1-$2-$3");
  }
}
