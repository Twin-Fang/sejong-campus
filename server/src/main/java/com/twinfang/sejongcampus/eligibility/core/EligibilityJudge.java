package com.twinfang.sejongcampus.eligibility.core;

import static com.twinfang.sejongcampus.eligibility.core.ConditionResult.MATCH;
import static com.twinfang.sejongcampus.eligibility.core.ConditionResult.MISMATCH;
import static com.twinfang.sejongcampus.eligibility.core.ConditionResult.UNKNOWN;

import com.twinfang.sejongcampus.academic.core.AcademicStanding;
import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import com.twinfang.sejongcampus.member.core.Language;
import com.twinfang.sejongcampus.member.core.SecondMajor;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.math.BigDecimal;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Stream;

// 확실할 때만 MATCH나 MISMATCH를 준다. 조금이라도 애매하면 UNKNOWN이다
public final class EligibilityJudge {

  private static final Pattern DEPARTMENT_NAME = Pattern.compile(".+(과|학부|전공)$");
  private static final Pattern DEPARTMENT_GROUP = Pattern.compile("전 ?학|전체|모든|관련|유관|계열|타 ?학|대학원");

  // "직전 학기까지"는 전체 평균이다
  private static final Pattern LAST_TERM_GPA = Pattern.compile("(직전|지난|이전|최근) ?학기(?! ?까지)");
  private static final Pattern MAJOR_GPA = Pattern.compile("전공 ?(평균 ?)?평점");
  // 다른 요건이 섞이지 않게 문장 전체가 이 꼴일 때만 읽는다. 예: 본교 학사학위과정 3차 ~ 6차 학기생
  private static final Pattern SEMESTER_RANGE = Pattern.compile("(?:본교 ?)?(?:학사(?:학위)? ?과정 ?)?(\\d{1,2})차 ?~ ?(\\d{1,2})차 ?학기(?:생)?");
  private static final Pattern GRADUATE = Pattern.compile("대학원|석사|박사");

  private EligibilityJudge() {
  }

  public static Eligibility judge(Member member, AcademicStanding standing, AnalysisResult analysis) {
    List<Eligibility.Program> programs = analysis.programs().stream()
        .filter(program -> !program.conditions().isEmpty())
        .map(program -> judge(member, standing, program))
        .toList();
    Verdict best = programs.stream().map(Eligibility.Program::verdict).max(Comparator.naturalOrder()).orElse(null);
    return new Eligibility(best, programs);
  }

  private static Eligibility.Program judge(Member member, AcademicStanding standing, AnalysisResult.Program program) {
    List<Eligibility.Condition> conditions = program.conditions().stream()
        .map(condition -> judge(member, standing, condition))
        .toList();
    Verdict verdict = conditions.stream().anyMatch(c -> c.result() == MISMATCH) ? Verdict.NOT_ELIGIBLE
        : conditions.stream().anyMatch(c -> c.result() == UNKNOWN) ? Verdict.CHECK
        : Verdict.ELIGIBLE;
    return new Eligibility.Program(program.program(), verdict, conditions);
  }

  private static Eligibility.Condition judge(Member member, AcademicStanding standing, AnalysisResult.Condition condition) {
    Outcome outcome = switch (condition.type()) {
      case GRADE -> grade(member.getGrade(), condition.grades());
      case ENROLLMENT -> enrollment(member.getEnrollmentStatus(), condition.statuses());
      case DEPARTMENT -> department(member.getMajor(), member.getSecondMajor(), condition.departments());
      case GPA -> gpa(member.getGpa(), standing, condition);
      case LANGUAGE -> language(member.getLanguage(), condition.languages());
      // 회원에게 과정(학사·석사) 값이 없다
      case DEGREE -> Outcome.unknown();
      case OTHER -> semester(member, standing.semester(), condition);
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

  /** 포털 값이 "재학생", "재학중"처럼 올 수 있어 앞부분으로 맞춘다. 모르는 값이면 null이다 */
  public static String enrollmentOf(String status) {
    return status == null ? null : Stream.of("졸업예정", "졸업", "수료", "휴학", "재학")
        .filter(status.replace(" ", "")::startsWith)
        .findFirst()
        .orElse(null);
  }

  private static Outcome enrollment(String status, List<String> statuses) {
    String mine = enrollmentOf(status);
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

  // 직전 학기 평점은 본인이 고친 값이 학교에서 받은 값보다 먼저다. 전공 평점을 묻는 조건에는 학교에서 받은 값을 쓰지 않는다
  private static Outcome gpa(BigDecimal written, AcademicStanding standing, AnalysisResult.Condition condition) {
    String asked = condition.text() + " " + condition.evidence();
    boolean major = MAJOR_GPA.matcher(asked).find();
    boolean lastTerm = LAST_TERM_GPA.matcher(asked).find();
    BigDecimal school = major ? null : lastTerm ? standing.lastTermGrade() : standing.averageGrade();
    boolean useSchool = school != null && !(lastTerm && written != null);
    BigDecimal mine = useSchool ? school : written;
    if (mine == null || condition.minGpa() == null) {
      // 성적을 이미 받은 학생에게 성적을 받으라고 하지 않게 까닭을 적는다
      return major && standing.averageGrade() != null
          ? new Outcome(UNKNOWN, "전공 평점은 원문에서 확인해 주세요") : Outcome.unknown();
    }
    String source = useSchool ? "학교에서 받은 " + (lastTerm ? "직전 학기 평점 " : "전체 평점 ") : "내가 적은 평점 ";
    return Outcome.of(mine.compareTo(condition.minGpa()) >= 0, source + mine.stripTrailingZeros().toPlainString() + " 기준");
  }

  private static Outcome semester(Member member, Integer semester, AnalysisResult.Condition condition) {
    Matcher range = SEMESTER_RANGE.matcher(condition.text().strip());
    if (semester == null || !range.matches() || GRADUATE.matcher(condition.evidence()).find()) {
      return Outcome.unknown();
    }
    // 건축학과는 5년제라 공지가 기준 학기를 따로 두고, 편입처럼 학년과 학기 수가 어긋나면 몇 학기째인지 확실하지 않다
    String expectedGrade = String.valueOf(Math.min(4, (semester + 1) / 2));
    if (member.getMajor() == null || member.getMajor().contains("건축")
        || member.getGrade() == null || !member.getGrade().strip().equals(expectedGrade)) {
      return Outcome.unknown();
    }
    return Outcome.of(Integer.parseInt(range.group(1)) <= semester && semester <= Integer.parseInt(range.group(2)),
        "내 학기 수 " + semester + "학기 기준");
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
