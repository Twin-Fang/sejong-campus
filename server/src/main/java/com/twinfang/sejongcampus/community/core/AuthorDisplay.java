package com.twinfang.sejongcampus.community.core;

public enum AuthorDisplay {
  ANONYMOUS,
  PARTIAL,
  FULL;

  // 예: 20학번 컴퓨터공학과 김**. 이름 글자 수가 드러나지 않게 별은 항상 두 개다
  public String label(String studentId, String major, String name, Integer anonymousNumber) {
    if (this == ANONYMOUS) {
      return anonymousNumber == null ? "익명" : "익명 " + anonymousNumber;
    }
    String shownName = this == FULL ? name : name.substring(0, name.offsetByCodePoints(0, 1)) + "**";
    String shownMajor = major == null ? "" : major + " ";
    return studentId.substring(0, 2) + "학번 " + shownMajor + shownName;
  }
}
