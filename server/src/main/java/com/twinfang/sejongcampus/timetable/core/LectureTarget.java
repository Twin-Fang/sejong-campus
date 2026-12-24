package com.twinfang.sejongcampus.timetable.core;

import com.twinfang.sejongcampus.timetable.core.Curriculum.Major;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Stream;

// 이 학생이 들을 수 있는 강의인지 학교가 적은 수강대상으로 가린다. 확실하지 않으면 들을 수 있는 것으로 둔다
public record LectureTarget(Curriculum curriculum, String majorName, Major major, int entryYear, int grade) {

  private static final Pattern SPECIAL = Pattern.compile("외국인|영어트랙|한국어트랙|재수강|Honors|SHP|TOEIC|군 ?복무|군e-러닝|교환교류");
  private static final Set<String> SPECIAL_TYPES = Set.of("세종창의학기제", "취업지원처 인턴쉽");
  private static final Set<String> SPECIAL_CATEGORIES = Set.of("교직", "ROTC");
  private static final Set<String> MAJOR_CATEGORIES = Set.of("전필", "전선", "전기");
  private static final Pattern GRADES = Pattern.compile("(\\d)(?:~(\\d))?학년");
  private static final Pattern UNTIL_ENTRY = Pattern.compile("(\\d{2})(?:학번 ?(?:까지|이전)|학년도 및 그 이전)");
  // 강의의 수강대상과 개설 학과에 적힌 단과대학과 계열의 이름
  private static final Map<String, List<String>> GROUP_NAMES = Map.ofEntries(
      Map.entry("인문", List.of("인문과학", "인문사회계열")), Map.entry("사회", List.of("사회과학", "인문사회계열")),
      Map.entry("법학", List.of("사회과학", "인문사회계열")), Map.entry("경영", List.of("경영경제", "경상호텔관광계열")),
      Map.entry("호텔", List.of("호텔관광대학", "경상호텔관광계열")), Map.entry("계약호텔", List.of("호텔관광대학")),
      Map.entry("자연", List.of("자연과학", "자연생명계열")), Map.entry("생명", List.of("생명과학", "자연생명계열", "생명시스템학부")),
      Map.entry("IT", List.of("인공지능융합대학", "IT계열", "첨단융합계열")), Map.entry("창의소프트", List.of("인공지능융합대학", "창의소프트학부")),
      Map.entry("공과", List.of("공과대학", "공과계열")), Map.entry("예체능", List.of("예체능")), Map.entry("자유", List.of("자유전공")));

  public boolean canTake(Lecture lecture) {
    return !SPECIAL.matcher(lecture.remark()).find() && !SPECIAL_TYPES.contains(lecture.teachingType())
        && !SPECIAL_CATEGORIES.contains(lecture.category())
        && (!MAJOR_CATEGORIES.contains(lecture.category()) || isMine(lecture.department()))
        && fitsGrade(lecture.remark()) && fitsEntryYear(lecture.remark()) && fitsMajor(lecture.remark());
  }

  public boolean isMine(String department) {
    return department.equals(majorName) || majorName.startsWith(department + " ")
        || major != null && (curriculum.findMajor(department).filter(it -> it.key().equals(major.key())).isPresent()
        || myGroupNames().stream().anyMatch(department::equals));
  }

  private boolean fitsGrade(String remark) {
    Matcher matcher = GRADES.matcher(remark);
    if (!matcher.find()) {
      return true;
    }
    int from = Integer.parseInt(matcher.group(1));
    return grade >= from && grade <= (matcher.group(2) == null ? from : Integer.parseInt(matcher.group(2)));
  }

  private boolean fitsEntryYear(String remark) {
    Matcher matcher = UNTIL_ENTRY.matcher(remark);
    return !matcher.find() || entryYear % 100 <= Integer.parseInt(matcher.group(1));
  }

  private boolean fitsMajor(String remark) {
    if (major == null || remark.isEmpty()) {
      return true;
    }
    if (remark.contains("제외")) {
      return myGroupNames().stream().noneMatch(remark::contains);
    }
    List<Boolean> targets = Stream.of(remark.split("[,/]| 및 ")).map(this::isMyTarget).filter(Objects::nonNull).toList();
    return targets.isEmpty() || targets.contains(true);
  }

  // 학과나 계열 이름이 없는 글이면 null이다. 경영학이 호텔관광경영학에도 들어 있어 가장 긴 이름으로 본다
  private Boolean isMyTarget(String target) {
    String mine = curriculum.majors().keySet().stream().filter(name -> target.contains(name.replaceAll("(과|부|전공)$", "")))
        .max(Comparator.comparingInt(String::length)).orElse(null);
    if (mine != null) {
      return curriculum.majors().get(mine).key().equals(major.key());
    }
    boolean named = GROUP_NAMES.values().stream().flatMap(List::stream).anyMatch(target::contains);
    return named ? myGroupNames().stream().anyMatch(target::contains) : null;
  }

  private List<String> myGroupNames() {
    return major == null ? List.of() : GROUP_NAMES.getOrDefault(major.group(), List.of());
  }
}
