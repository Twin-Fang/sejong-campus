package com.twinfang.sejongcampus.timetable.core;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import java.math.BigDecimal;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;
import java.util.stream.Stream;

// 수강편람의 입학년도별 교과과정. 한 학기에 한 번 AI로 정리한 파일을 쓴다. 처음 값은 resources/curriculum.json이다
// majors는 학과(옛 이름 포함)의 계열과 지금 이름, renamed는 이름이 바뀐 과목, checks는 편람에 적힌 학과별 학점이다
@JsonIgnoreProperties(ignoreUnknown = true)
public record Curriculum(String source, Map<String, Major> majors, Map<String, String> renamed, List<Balanced> balanced,
    List<Course> courses, List<Check> checks) {

  public record Major(String group, String key) {
  }

  // credits학점을 areas 가운데 own에 내 계열이 없는 영역에서 듣는다
  public record Balanced(int year, int page, BigDecimal credits, int fromGrade, List<Area> areas) {
  }

  public record Area(String name, List<String> own) {
  }

  // to는 계열이나 학과, except는 뺄 학과다. semester가 0이면 두 학기 모두다. pick이 있으면 같은 이수구분에서 그만큼만 고른다
  public record Course(int year, int page, String category, String course, BigDecimal credits, int fromGrade, int toGrade,
      int semester, List<String> to, List<String> except, Integer pick) {

    // 건축학과만 5년제다. 다른 학과나 계열이 함께 있으면 4학년까지다
    private int lastGrade() {
      return to.stream().allMatch("건축학과"::equals) ? 5 : 4;
    }

    private boolean isFor(Major major) {
      return (to.contains(major.group()) || to.contains(major.key())) && (except == null || !except.contains(major.key()));
    }
  }

  public record Check(int year, String major, String category, BigDecimal credits) {
  }

  // 생명시스템학부 식품생명공학전공처럼 학부가 앞에 붙은 이름도 찾는다
  public Optional<Major> findMajor(String name) {
    return majors.entrySet().stream().filter(entry -> name.endsWith(entry.getKey()))
        .max(Comparator.comparingInt(entry -> entry.getKey().length())).map(Map.Entry::getValue);
  }

  public List<Course> getCourses(int year, Major major) {
    return courses.stream().filter(course -> course.year() == year && course.isFor(major)).toList();
  }

  public Optional<Balanced> findBalanced(int year) {
    return balanced.stream().filter(it -> it.year() == year).findFirst();
  }

  public String currentName(String course) {
    return renamed.getOrDefault(course, course);
  }

  // 정리하다 빠뜨리거나 잘못 옮긴 것을 편람의 합계로 찾는다
  public List<String> findProblems() {
    if (Stream.of(source, majors, renamed, balanced, courses, checks).anyMatch(Objects::isNull) || source.isBlank()
        || courses.isEmpty() || checks.isEmpty()) {
      return List.of("source, majors, renamed, balanced, courses, checks가 모두 있어야 해요.");
    }
    if (courses.stream().anyMatch(course -> isBlank(course.course()) || isBlank(course.category()) || course.credits() == null
        || course.to() == null || course.to().isEmpty() || course.to().stream().anyMatch(Curriculum::isBlank)
        || course.semester() < 0 || course.semester() > 2 || course.fromGrade() < 1 || course.toGrade() < course.fromGrade())) {
      return List.of("과목의 이름, 이수구분, 학점, 대상, 학년과 학기를 모두 적어야 해요.");
    }
    List<String> wrongGrades = courses.stream().filter(course -> course.toGrade() > course.lastGrade())
        .map(course -> "%d학년도 %s: 대상 학년은 %d학년까지 적을 수 있어요.".formatted(course.year(), course.course(), course.lastGrade())).toList();
    if (!wrongGrades.isEmpty()) {
      return wrongGrades;
    }
    return checks.stream().flatMap(check -> {
      Major major = majors.get(check.major());
      if (major == null) {
        return Stream.of("%s의 계열이 없어요.".formatted(check.major()));
      }
      BigDecimal sum = sumCredits(check.year(), major, check.category());
      return sum.compareTo(check.credits()) == 0 ? Stream.empty() : Stream.of("%d학년도 %s %s: 편람은 %s학점인데 과목을 더하면 %s학점이에요."
          .formatted(check.year(), check.major(), check.category(), check.credits().toPlainString(), sum.toPlainString()));
    }).toList();
  }

  private static boolean isBlank(String value) {
    return value == null || value.isBlank();
  }

  private BigDecimal sumCredits(int year, Major major, String category) {
    List<Course> found = getCourses(year, major).stream().filter(course -> course.category().equals(category)).toList();
    BigDecimal required = found.stream().filter(course -> course.pick() == null).map(Course::credits).reduce(BigDecimal.ZERO, BigDecimal::add);
    // 고르는 과목은 학점이 다를 수 있어 가장 적은 학점으로 센다
    return found.stream().filter(course -> course.pick() != null).min(Comparator.comparing(Course::credits))
        .map(course -> required.add(course.credits().multiply(BigDecimal.valueOf(course.pick())))).orElse(required);
  }
}
