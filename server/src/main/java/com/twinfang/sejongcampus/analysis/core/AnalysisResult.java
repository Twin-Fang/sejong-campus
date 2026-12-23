package com.twinfang.sejongcampus.analysis.core;

import com.twinfang.sejongcampus.member.core.Interest;
import jakarta.validation.constraints.NotNull;
import java.math.BigDecimal;
import java.util.List;

// 원문에서 읽은 값이다. 모양은 worker/app/analyzer.py와 같고, 원문에 없는 값은 null이나 빈 목록이다
public record AnalysisResult(
    // 신청받는 글인지. 본문이 없어 판단할 수 없으면 null
    Boolean accepting,
    @NotNull List<Program> programs,
    @NotNull List<String> submissions,
    ApplyDate applyStart,
    ApplyDate applyEnd,
    Category category,
    Event event,
    Place place) {

  // 공지에 바로 붙은 조건이면 program이 null이다. 한 프로그램의 조건은 모두 만족해야 한다
  public record Program(String program, List<Condition> conditions) {
  }

  public enum ConditionType { GRADE, ENROLLMENT, DEPARTMENT, DEGREE, GPA, LANGUAGE, OTHER }

  // type에 해당하는 값만 채워진다. 목록 안의 값은 하나만 맞아도 된다
  public record Condition(ConditionType type, String text, String evidence, List<Integer> grades, List<String> statuses,
      List<String> departments, List<String> degrees, BigDecimal minGpa, List<LanguageScore> languages) {
  }

  // 점수가 아니라 등급으로 정한 시험(오픽 IM2, JLPT N2 등)은 minScore 대신 level을 쓴다
  public record LanguageScore(String test, BigDecimal minScore, String level) {
  }

  // date는 yyyy-MM-dd, time은 원문에 시각이 있을 때만 HH:mm. JSON 컬럼 직렬화기가 java.time을 다루지 못해 문자열이다
  public record ApplyDate(String date, String time, String evidence) {
  }

  public record Category(Interest code, String evidence) {
  }

  // start·end는 시각을 알면 2026-12-22T14:00, 모르면 2026-12-22 (web/lib/api.ts의 CampusEvent와 같다)
  public record Event(String start, String end, boolean timeKnown, String evidence) {
  }

  public record Place(String text, List<String> buildings, String evidence) {
  }
}
