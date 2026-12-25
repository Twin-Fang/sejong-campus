package com.twinfang.sejongcampus.community.core;

import com.twinfang.sejongcampus.member.core.AdmissionYear;

public enum AuthorDisplay {
  ANONYMOUS,
  PARTIAL,
  FULL;

  // 예: 20학번 컴퓨터공학과 김**, 20학번 컴퓨터공학과 익명 3. 학번과 학과는 늘 보이고 이름만 가린다.
  // 이름 글자 수가 드러나지 않게 별은 항상 두 개다
  public String label(String studentId, String major, String name, Integer anonymousNumber) {
    String shownName = switch (this) {
      case ANONYMOUS -> anonymousNumber == null ? "익명" : "익명 " + anonymousNumber;
      case PARTIAL -> name.substring(0, name.offsetByCodePoints(0, 1)) + "**";
      case FULL -> name;
    };
    String shownMajor = major == null ? "" : major + " ";
    String admissionYear = AdmissionYear.of(studentId);
    String shownYear = admissionYear.isEmpty() ? "" : admissionYear + "학번 ";
    return shownYear + shownMajor + shownName;
  }
}
