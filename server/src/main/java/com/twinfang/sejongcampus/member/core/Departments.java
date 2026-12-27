package com.twinfang.sejongcampus.member.core;

import java.util.List;
import java.util.Map;

/** 단과대와 그 학과. 복수전공·부전공으로 고를 수 있다. web/lib/departments.ts, 앱의 departments.dart와 같아야 한다. */
public final class Departments {

  private static final Map<String, List<String>> COLLEGES = Map.ofEntries(
      Map.entry("인문과학대학", List.of(
          "국어국문학과", "국제학부 영어데이터융합전공", "국제학부 국제일본학전공", "국제학부 중국통상학전공", "역사학과", "교육학과", "글로벌인재학부 한국언어문화전공", "글로벌인재학부 국제통상전공",
          "글로벌인재학부 국제협력전공")),
      Map.entry("사회과학대학", List.of(
          "행정학과", "미디어커뮤니케이션학과", "법학과")),
      Map.entry("경영경제대학", List.of(
          "경영학부", "경제학과")),
      Map.entry("호텔관광대학", List.of(
          "호텔관광외식경영학부 호텔관광경영학전공", "호텔관광외식경영학부 외식경영학전공", "호텔외식관광프랜차이즈경영학과", "조리서비스경영학과", "호텔외식비즈니스학과")),
      Map.entry("자연과학대학", List.of(
          "수학통계학과", "물리천문학과", "화학과")),
      Map.entry("생명과학대학", List.of(
          "생명시스템학부 식품생명공학전공", "생명시스템학부 바이오융합공학전공", "생명시스템학부 바이오산업자원공학전공", "스마트생명산업융합학과")),
      Map.entry("인공지능융합대학", List.of(
          "AI융합전자공학과", "반도체시스템공학과", "컴퓨터공학과", "정보보호학과", "양자지능정보학과", "창의소프트학부 디자인이노베이션전공", "창의소프트학부 만화애니메이션텍전공", "지능IoT학과", "사이버국방학과",
          "국방AI로봇융합공학과", "인공지능데이터사이언스학과", "AI로봇학과", "지능정보융합학과", "콘텐츠소프트웨어학과", "소프트웨어학과")),
      Map.entry("공과대학", List.of(
          "건축공학과", "건축학과", "건설환경공학과", "환경융합공학과", "에너지자원공학과", "기계공학과", "우주항공시스템공학부 우주항공공학전공", "우주항공시스템공학부 지능형드론융합전공",
          "우주항공시스템공학부 항공시스템공학전공", "나노신소재공학과", "양자원자력공학과", "국방AI융합시스템공학과")),
      Map.entry("예체능대학", List.of(
          "회화과", "패션디자인학과", "음악과", "체육학과", "무용과", "영화예술학과")),
      Map.entry("대양휴머니티칼리지", List.of(
          "자유전공학부")),
      Map.entry("대양글로벌칼리지", List.of(
          "글로벌자유전공학부", "국제인문사회학부 한국언어문화교육전공", "국제인문사회학부 국제통상전공", "국제인문사회학부 국제협력전공", "융합기술학부 AI소프트웨어전공", "융합기술학부 스마트모빌리티전공",
          "엔터테인먼트콘텐츠학부 케이팝엔터테인먼트전공", "엔터테인먼트콘텐츠학부 공연영상콘텐츠전공", "엔터테인먼트콘텐츠학부 현대음악전공")));

  private Departments() {
  }

  public static boolean contains(String name) {
    return COLLEGES.values().stream().anyMatch(names -> names.contains(name));
  }

  public static boolean isCollege(String name) {
    return COLLEGES.containsKey(name);
  }

  /** 학부만 알거나 전공 이름이 바뀌었으면 학부 이름으로 찾는다. 모르는 학과면 null이다 */
  public static String collegeOf(String name) {
    String school = name.split(" ")[0];
    return COLLEGES.entrySet().stream()
        .filter(college -> college.getValue().stream().anyMatch(it -> it.equals(name) || it.startsWith(school + " ")))
        .map(Map.Entry::getKey).findFirst().orElse(null);
  }
}
