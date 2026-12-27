package com.twinfang.sejongcampus.event.core;

import com.twinfang.sejongcampus.eligibility.core.EligibilityJudge;
import java.util.List;
import java.util.Set;

/** 이 행사에 신청할 수 있는지. ENROLLMENT는 재학 상태가, DEPARTMENT는 학과가 맞지 않는 것이다 */
public enum Eligibility {
  OK, ENROLLMENT, DEPARTMENT;

  private static final Set<String> ENROLLED = Set.of("재학", "졸업예정");

  public static Eligibility of(String enrollmentStatus, String major, boolean leaveAllowed, List<String> departments) {
    String enrollment = EligibilityJudge.enrollmentOf(enrollmentStatus);
    boolean enrolled = enrollment != null && (ENROLLED.contains(enrollment) || (leaveAllowed && enrollment.equals("휴학")));
    if (!enrolled) {
      return ENROLLMENT;
    }
    return departments.isEmpty() || departments.contains(major) ? OK : DEPARTMENT;
  }
}
