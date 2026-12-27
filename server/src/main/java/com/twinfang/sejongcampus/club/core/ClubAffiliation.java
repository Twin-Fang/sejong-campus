package com.twinfang.sejongcampus.club.core;

import com.twinfang.sejongcampus.member.core.Departments;
import java.util.Map;

/** 명부에 적는 계열과 학과. 총동아리연합회는 25학번 기준의 계열 이름을 쓴다 */
public record ClubAffiliation(String track, String department) {

  // 2025학년도 정시모집요강의 "모집단위·전공"과 "계열 선발 안내"에서 옮겼다
  // https://addon.jinhakapply.com/nesin/1095/2025/2025%EC%A0%95%EC%8B%9C_%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95.pdf
  // 대양휴머니티칼리지와 대양글로벌칼리지는 계열이 없어 단과대 이름을 그대로 쓴다
  private static final Map<String, String> TRACKS = Map.of(
      "인문과학대학", "인문사회계열",
      "사회과학대학", "인문사회계열",
      "경영경제대학", "경상호텔관광계열",
      "호텔관광대학", "경상호텔관광계열",
      "자연과학대학", "자연생명계열",
      "생명과학대학", "자연생명계열",
      "인공지능융합대학", "IT계열",
      "공과대학", "공과계열",
      "예체능대학", "예체능계열");

  /** 전공을 정하지 않아 단과대나 계열만 있으면 계열에 적고 학과를 비운다. 모르는 학과면 계열이 비어 있다 */
  public static ClubAffiliation of(String major) {
    if (major == null || major.isBlank()) {
      return new ClubAffiliation(null, null);
    }
    if (Departments.isCollege(major) || major.endsWith("계열")) {
      return new ClubAffiliation(major, null);
    }
    String college = Departments.collegeOf(major);
    return new ClubAffiliation(college == null ? null : TRACKS.getOrDefault(college, college), major);
  }
}
