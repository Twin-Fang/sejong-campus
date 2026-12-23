package com.twinfang.sejongcampus.member.core;

import java.util.List;

// 포털에서 받아 저장하는 값. 필드 이름이 그대로 동의 화면의 항목이 된다
public record PortalProfile(String studentId, String name, String major, String grade, String enrollmentStatus) {

  public static final List<String> CONSENT_ITEMS = List.of("studentId", "name", "major", "grade", "enrollmentStatus");
}
