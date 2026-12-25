package com.twinfang.sejongcampus.notice.application.service;

import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/**
 * 학과 게시판의 출처 이름과 그 게시판을 보는 학과. 게시판 이름은 worker/app/sources.py와 같아야 하고,
 * 학과 이름은 web/lib/departments.ts와 같아야 화면이 거를 수 있다. 기관 게시판은 학과 글이 아니다.
 */
final class DepartmentBoards {

  // 게시판 이름이 곧 학과 이름인 곳
  private static final Set<String> NAMED_AFTER_DEPARTMENT = Set.of(
      "행정학과", "우주항공시스템공학부 우주항공공학전공", "우주항공시스템공학부 항공시스템공학전공", "인공지능데이터사이언스학과", "지능정보융합학과", "AI융합전자공학과",
      "창의소프트학부 만화애니메이션텍전공", "수학통계학과", "건축공학과", "건축학과", "생명시스템학부 바이오산업자원공학전공", "건설환경공학과", "사이버국방학과", "컴퓨터공학과", "화학과",
      "국제학부 중국통상학전공", "호텔관광외식경영학부 외식경영학전공", "국방AI로봇융합공학과", "무용과", "국방AI융합시스템공학과", "환경융합공학과", "교육학과", "에너지자원공학과",
      "국제학부 영어데이터융합전공", "경제학과", "패션디자인학과", "호텔외식관광프랜차이즈경영학과", "생명시스템학부 식품생명공학전공", "조리서비스경영학과", "역사학과",
      "호텔관광외식경영학부 호텔관광경영학전공", "호텔외식비즈니스학과", "생명시스템학부 바이오융합공학전공", "창의소프트학부 디자인이노베이션전공", "우주항공시스템공학부 지능형드론융합전공",
      "지능IoT학과", "정보보호학과", "국제학부 국제일본학전공", "국어국문학과", "법학과", "미디어커뮤니케이션학과", "기계공학과", "경영학부", "음악과", "나노신소재공학과", "물리천문학과",
      "회화과", "양자지능정보학과", "양자원자력공학과", "스마트생명산업융합학과", "AI로봇학과", "반도체시스템공학과");

  // 게시판 이름과 학과가 다르거나 여러 학과가 함께 쓰는 곳
  private static final Map<String, List<String>> OTHERS = Map.ofEntries(
      Map.entry("글로벌인재학부 국제협력전공",
          List.of("글로벌인재학부 국제협력전공", "국제인문사회학부 국제협력전공")),
      Map.entry("글로벌인재학부 국제통상전공",
          List.of("글로벌인재학부 국제통상전공", "국제인문사회학부 국제통상전공")),
      Map.entry("국제인문사회학부 한국언어문화교육전공",
          List.of("국제인문사회학부 한국언어문화교육전공", "글로벌인재학부 한국언어문화전공")),
      Map.entry("콘텐츠소프트웨어학과",
          List.of("콘텐츠소프트웨어학과", "소프트웨어학과")),
      Map.entry("인공지능데이터사이언스학과 학부",
          List.of("인공지능데이터사이언스학과")),
      Map.entry("체육학과 취업",
          List.of("체육학과")));

  // 단과대학 게시판과 그 단과대학의 학과
  private static final Map<String, List<String>> COLLEGES = Map.of(
      "인문과학대학", List.of("국어국문학과", "국제학부 영어데이터융합전공", "국제학부 국제일본학전공", "국제학부 중국통상학전공", "역사학과", "교육학과",
          "글로벌인재학부 한국언어문화전공", "글로벌인재학부 국제통상전공", "글로벌인재학부 국제협력전공"),
      "경영경제대학", List.of("경영학부", "경제학과"),
      "호텔관광대학", List.of("호텔관광외식경영학부 호텔관광경영학전공", "호텔관광외식경영학부 외식경영학전공", "호텔외식관광프랜차이즈경영학과", "조리서비스경영학과",
          "호텔외식비즈니스학과"),
      "자연과학대학", List.of("수학통계학과", "물리천문학과", "화학과"));

  private DepartmentBoards() {
  }

  static List<String> departmentsOf(String source) {
    if (OTHERS.containsKey(source)) {
      return OTHERS.get(source);
    }
    return NAMED_AFTER_DEPARTMENT.contains(source) ? List.of(source) : null;
  }

  // 단과대학 글은 다른 단과대학의 학과로 확인될 때만 뺀다. 전공배정처럼 계열이나 자유전공 학생에게 필요한 글이 있어, 모르는 이름이면 보인다
  static boolean isHiddenFrom(String source, String department) {
    List<String> departments = departmentsOf(source);
    if (departments != null) {
      return department == null || !departments.contains(department);
    }
    return COLLEGES.containsKey(source) && isDepartment(department) && !COLLEGES.get(source).contains(department);
  }

  private static boolean isDepartment(String name) {
    return name != null && Stream.concat(Stream.of(NAMED_AFTER_DEPARTMENT), OTHERS.values().stream())
        .anyMatch(departments -> departments.contains(name));
  }

  // 학과와 그 단과대학의 게시판. 학과를 모르면 비어 있다
  static Set<String> sourcesOf(String department) {
    if (department == null) {
      return Set.of();
    }
    return Stream.of(NAMED_AFTER_DEPARTMENT, OTHERS.keySet(), COLLEGES.keySet())
        .flatMap(Set::stream)
        .filter(source -> COLLEGES.containsKey(source)
            ? COLLEGES.get(source).contains(department)
            : departmentsOf(source).contains(department))
        .collect(Collectors.toSet());
  }

  static Set<String> sourcesHiddenFrom(String department) {
    return Stream.of(NAMED_AFTER_DEPARTMENT, OTHERS.keySet(), COLLEGES.keySet())
        .flatMap(Set::stream)
        .filter(source -> isHiddenFrom(source, department))
        .collect(Collectors.toSet());
  }
}
