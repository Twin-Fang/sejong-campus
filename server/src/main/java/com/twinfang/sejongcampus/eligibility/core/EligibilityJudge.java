package com.twinfang.sejongcampus.eligibility.core;

import static com.twinfang.sejongcampus.eligibility.core.ConditionResult.MATCH;
import static com.twinfang.sejongcampus.eligibility.core.ConditionResult.MISMATCH;
import static com.twinfang.sejongcampus.eligibility.core.ConditionResult.UNKNOWN;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import com.twinfang.sejongcampus.member.core.Language;
import com.twinfang.sejongcampus.member.core.SecondMajor;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;
import java.util.regex.Pattern;
import java.util.stream.Stream;

// 확실할 때만 MATCH나 MISMATCH를 준다. 조금이라도 애매하면 UNKNOWN이다
public final class EligibilityJudge {

  private static final Pattern DEPARTMENT_NAME = Pattern.compile(".+(과|학부|전공)$");
  private static final Pattern DEPARTMENT_GROUP = Pattern.compile("전 ?학|전체|모든|관련|유관|계열|타 ?학|대학원");

  private EligibilityJudge() {
  }

  public static Eligibility judge(Member member, AnalysisResult analysis) {
    List<Eligibility.Program> programs = analysis.programs().stream()
        .filter(program -> !program.conditions().isEmpty())
        .map(program -> judge(member, program))
        .toList();
    Verdict best = programs.stream().map(Eligibility.Program::verdict).max(Comparator.naturalOrder()).orElse(null);
    return new Eligibility(best, programs);
  }

  private static Eligibility.Program judge(Member member, AnalysisResult.Program program) {
    List<Eligibility.Condition> conditions = program.conditions().stream()
        .map(condition -> judge(member, condition))
        .toList();
    Verdict verdict = conditions.stream().anyMatch(c -> c.result() == MISMATCH) ? Verdict.NOT_ELIGIBLE
        : conditions.stream().anyMatch(c -> c.result() == UNKNOWN) ? Verdict.CHECK
        : Verdict.ELIGIBLE;
    return new Eligibility.Program(program.program(), verdict, conditions);
  }

  private static Eligibility.Condition judge(Member member, AnalysisResult.Condition condition) {
    Outcome outcome = switch (condition.type()) {
      case GRADE -> grade(member.getGrade(), condition.grades());
      case ENROLLMENT -> enrollment(member.getEnrollmentStatus(), condition.statuses());
      case DEPARTMENT -> department(member.getMajor(), member.getSecondMajor(), condition.departments());
      case GPA -> gpa(member, condition);
      case LANGUAGE -> language(member.getLanguage(), condition.languages());
      // 회원에게 과정(학사·석사) 값이 없고, OTHER는 규칙으로 견줄 수 없다
      case DEGREE, OTHER -> Outcome.unknown();
    };
    return new Eligibility.Condition(condition.type(), condition.text(), condition.evidence(), outcome.result(), outcome.basis());
  }

  private static Outcome grade(String grade, List<Integer> grades) {
    if (grade == null || !grade.strip().matches("[1-9]") || grades == null || grades.isEmpty()) {
      return Outcome.unknown();
    }
    int mine = Integer.parseInt(grade.strip());
    return Outcome.of(grades.contains(mine), "내 학년 " + mine + "학년 기준");
  }

  private static Outcome enrollment(String status, List<String> statuses) {
    // 포털 값이 "재학생", "재학중"처럼 올 수 있어 앞부분으로 맞춘다
    String mine = status == null ? null : Stream.of("졸업예정", "졸업", "수료", "휴학", "재학")
        .filter(status.replace(" ", "")::startsWith)
        .findFirst()
        .orElse(null);
    if (mine == null || statuses == null || statuses.isEmpty()) {
      return Outcome.unknown();
    }
    String basis = "내 재학 상태 " + mine + " 기준";
    if (statuses.contains(mine)) {
      return new Outcome(MATCH, basis);
    }
    // 졸업예정인지는 재학 상태만으로 알 수 없다
    if (statuses.contains("졸업예정") && !mine.equals("졸업")) {
      return new Outcome(UNKNOWN, basis);
    }
    return new Outcome(MISMATCH, basis);
  }

  private static Outcome department(String major, SecondMajor second, List<String> departments) {
    if (major == null || major.isBlank() || departments == null || departments.isEmpty()) {
      return Outcome.unknown();
    }
    String kind = second == null ? null : second.kind() == SecondMajor.Kind.MINOR ? "부전공" : "복수전공";
    if (departments.stream().anyMatch(department -> isSame(major, department))) {
      return new Outcome(MATCH, "주전공 " + major + " 기준");
    }
    if (second != null && departments.stream().anyMatch(department -> isSame(second.department(), department))) {
      return new Outcome(MATCH, kind + " " + second.department() + " 기준");
    }
    // 적지 않은 복수전공·부전공이 맞을 수 있다
    if (second == null) {
      return new Outcome(UNKNOWN, "주전공 " + major + " 기준, 복수전공·부전공은 적지 않았어요");
    }
    String basis = "주전공 " + major + ", " + kind + " " + second.department() + " 기준";
    boolean unsure = departments.stream()
        .anyMatch(department -> isUnclear(major, department) || isUnclear(second.department(), department));
    return new Outcome(unsure ? UNKNOWN : MISMATCH, basis);
  }

  // 학과 전체 이름이나 "학부 전공"의 한쪽이 그대로 같을 때만 같은 학과로 본다
  private static boolean isSame(String mine, String required) {
    String target = squash(required);
    return squash(mine).equals(target) || Arrays.stream(mine.split(" ")).anyMatch(target::equals);
  }

  // 학과 이름 꼴이 아니거나, 이름이 일부 겹치거나, 한쪽은 학부만 다른 쪽은 전공만 알면 다르다고 말할 수 없다
  private static boolean isUnclear(String mine, String required) {
    if (!DEPARTMENT_NAME.matcher(required.strip()).matches() || DEPARTMENT_GROUP.matcher(required).find()) {
      return true;
    }
    boolean overlaps = Arrays.stream(mine.split(" "))
        .anyMatch(part -> Arrays.stream(required.split(" "))
            .anyMatch(other -> part.contains(other) || other.contains(part)));
    boolean onlySchool = !mine.contains(" ") && mine.endsWith("학부") && required.endsWith("전공");
    boolean onlyTrack = !mine.contains(" ") && mine.endsWith("전공") && required.endsWith("학부");
    return overlaps || onlySchool || onlyTrack;
  }

  private static Outcome gpa(Member member, AnalysisResult.Condition condition) {
    if (member.getGpa() == null || condition.minGpa() == null) {
      return Outcome.unknown();
    }
    return Outcome.of(member.getGpa().compareTo(condition.minGpa()) >= 0,
        "내가 적은 평점 " + member.getGpa().stripTrailingZeros().toPlainString() + " 기준");
  }

  private static Outcome language(Language mine, List<AnalysisResult.LanguageScore> required) {
    if (mine == null || required == null) {
      return Outcome.unknown();
    }
    AnalysisResult.LanguageScore same = required.stream()
        .filter(score -> Objects.equals(squash(score.test()), squash(mine.test())) && score.minScore() != null)
        .findFirst()
        .orElse(null);
    if (same == null) {
      return Outcome.unknown();
    }
    String basis = "내가 적은 " + mine.test() + " " + mine.score().stripTrailingZeros().toPlainString() + " 기준";
    if (mine.score().compareTo(same.minScore()) >= 0) {
      return new Outcome(MATCH, basis);
    }
    // 다른 시험도 되는 조건이면 적지 않은 점수로 맞을 수 있다
    return new Outcome(required.size() == 1 ? MISMATCH : UNKNOWN, basis);
  }

  private static String squash(String text) {
    return text == null ? "" : text.replace(" ", "");
  }

  private record Outcome(ConditionResult result, String basis) {

    static Outcome unknown() {
      return new Outcome(UNKNOWN, null);
    }

    static Outcome of(boolean matches, String basis) {
      return new Outcome(matches ? MATCH : MISMATCH, basis);
    }
  }
}
