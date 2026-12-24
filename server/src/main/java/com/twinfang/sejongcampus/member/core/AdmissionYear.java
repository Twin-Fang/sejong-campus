package com.twinfang.sejongcampus.member.core;

// 학번은 숫자 8자리이고 앞 두 자리가 입학 연도다. 교번 같은 다른 아이디에는 입학 연도가 없다
public final class AdmissionYear {

  private AdmissionYear() {
  }

  // 이미 나간 앱이 null을 읽지 못해서 없으면 빈 글자로 준다
  public static String of(String studentId) {
    return studentId.matches("[0-9]{8}") ? studentId.substring(0, 2) : "";
  }
}
