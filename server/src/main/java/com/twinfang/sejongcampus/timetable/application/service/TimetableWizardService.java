package com.twinfang.sejongcampus.timetable.application.service;

import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.CourseState;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.RequiredCourse;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.RequiredGroup;
import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import com.twinfang.sejongcampus.academic.core.AcademicData.CompletedCourse;
import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.coursereview.infrastructure.repository.CourseReviewRepository;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditHistory;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.core.AdmissionYear;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient.TimetableWish;
import com.twinfang.sejongcampus.timetable.application.dto.request.WizardConditionRequest;
import com.twinfang.sejongcampus.timetable.application.dto.request.WizardRequest;
import com.twinfang.sejongcampus.timetable.application.dto.response.WizardConditionResponse;
import com.twinfang.sejongcampus.timetable.application.dto.response.WizardPlansResponse;
import com.twinfang.sejongcampus.timetable.application.dto.response.WizardPlansResponse.Plan;
import com.twinfang.sejongcampus.timetable.application.dto.response.WizardResponse;
import com.twinfang.sejongcampus.timetable.core.Curriculum;
import com.twinfang.sejongcampus.timetable.core.Curriculum.Area;
import com.twinfang.sejongcampus.timetable.core.Curriculum.Course;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import com.twinfang.sejongcampus.timetable.core.Lecture.Slot;
import com.twinfang.sejongcampus.timetable.core.LectureTarget;
import com.twinfang.sejongcampus.timetable.core.TimetablePlanner;
import com.twinfang.sejongcampus.timetable.core.WizardCondition;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.DoubleStream;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// 들을 과목을 고르고 겹치지 않는 시간표를 만든다. 학교와 워커를 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션을 걸지 않는다
@Service
@RequiredArgsConstructor
public class TimetableWizardService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int SUGGESTION_LIMIT = 20;
  private static final int SUGGESTION_PER_KIND = 6;
  private static final int REQUIRED_CREDIT_LIMIT = 18;
  private static final double NO_REVIEW_RATING = 3;
  private static final Map<String, String> CATEGORY_NAMES = Map.of("공필", "공통필수", "균필", "균형교양", "기필", "학문기초",
      "전기", "전공기초", "전필", "전공필수", "전선", "전공선택", "교선", "교양선택");
  private static final List<String> WEEKDAYS = List.of("월", "화", "수", "목", "금");

  private final TimetableService timetableService;
  private final CurriculumService curriculumService;
  private final MemberService memberService;
  private final AcademicService academicService;
  private final CourseReviewRepository reviewRepository;
  private final CreditService creditService;
  private final SettingService settingService;
  private final WorkerClient workerClient;

  // taken은 이미 들었거나 듣는 과목의 학수번호와 이름이다. 성적을 받지 않은 학생이면 비어 있다
  private record Student(LectureTarget target, int semester, List<RequiredGroup> groups, Set<String> taken, boolean verified) {

    private boolean hasTaken(String courseNumber, String name) {
      return taken.contains(courseNumber) || taken.contains(name);
    }
  }

  public WizardResponse start(UUID memberId, int year, String termCode) {
    Term term = timetableService.getTerm(year, termCode);
    List<Lecture> all = timetableService.getLectures(term);
    Curriculum curriculum = curriculumService.getCurriculum();
    Student student = toStudent(memberId, curriculum, term);
    LectureTarget target = student.target();
    Map<String, List<Lecture>> open = all.stream().filter(target::canTake)
        .filter(lecture -> !student.hasTaken(lecture.courseNumber(), lecture.name()))
        .collect(Collectors.groupingBy(Lecture::name, LinkedHashMap::new, Collectors.toList()));
    List<Course> handbook = target.major() == null ? List.of() : curriculum.getCourses(target.entryYear(), target.major());

    Map<String, WizardResponse.Course> required = new LinkedHashMap<>();
    Map<String, WizardResponse.Course> suggested = new LinkedHashMap<>();
    if (student.verified()) {
      addSchoolRequirements(student, curriculum, handbook, open, required, suggested);
    } else {
      addHandbookCourses(student, curriculum, handbook, open, required, suggested);
    }
    addMajorCourses(student, open, required, suggested);
    addBalanced(student, curriculum, open, suggested);
    moveOverLimit(required, suggested);
    long scheduled = all.stream().filter(lecture -> !lecture.slots().isEmpty()).count();
    return new WizardResponse(target.grade(), !handbook.isEmpty(), student.verified(), scheduled * 2 > all.size(),
        settingService.getInt(SettingDefinition.CREDIT_QUESTION_PRICE), List.copyOf(required.values()),
        suggested.entrySet().stream().filter(entry -> !required.containsKey(entry.getKey())).map(Map.Entry::getValue)
            .limit(SUGGESTION_LIMIT).toList());
  }

  // 글을 조건으로 바꾸는 데만 AI를 쓴다. 이름, 학번, 성적은 보내지 않는다
  public WizardConditionResponse readCondition(UUID memberId, WizardConditionRequest request) {
    List<Lecture> all = timetableService.getLectures(timetableService.getTerm(request.year(), request.termCode()));
    String text = workerClient.maskQuestion(request.text());
    CreditHistory payment = creditService.payForQuestion(memberId, request.price())
        .orElseThrow(() -> new CustomException(ErrorCode.INSUFFICIENT_CREDIT));
    try {
      TimetableWish wish = workerClient.readTimetableWish(text, request.condition());
      List<String> unsupported = new ArrayList<>(wish.unsupported());
      List<WizardResponse.Course> add = wish.addCourses().stream()
          .flatMap(name -> findByName(all, name, unsupported).stream())
          .map(lecture -> toCourse(lecture, "직접 넣어 달라고 했어요")).toList();
      List<String> remove = wish.removeCourses().stream().flatMap(name -> findByName(all, name, unsupported).stream())
          .map(Lecture::courseNumber).toList();
      return new WizardConditionResponse(wish.condition(), add, remove, unsupported, creditService.getStatus(memberId));
    } catch (RuntimeException e) {
      creditService.refundQuestion(payment);
      throw e;
    }
  }

  public WizardPlansResponse plan(UUID memberId, WizardRequest request) {
    Term term = timetableService.getTerm(request.year(), request.termCode());
    LectureTarget target = toStudent(memberId, curriculumService.getCurriculum(), term).target();
    Map<String, List<Lecture>> byCourse = timetableService.getLectures(term).stream()
        .collect(Collectors.groupingBy(Lecture::courseNumber));
    Map<String, String> names = new LinkedHashMap<>();
    request.required().stream().distinct().forEach(number -> names.put(number,
        Optional.ofNullable(byCourse.get(number)).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND)).getFirst().name()));
    List<List<Lecture>> required = names.keySet().stream().map(number -> toSections(byCourse.get(number), target)).toList();
    List<List<Lecture>> optional = request.optional().stream().distinct()
        .filter(number -> byCourse.containsKey(number) && !names.containsKey(number))
        .map(number -> toSections(byCourse.get(number), target)).toList();

    Map<String, Double> ratings = reviewRepository.findSummaries(
            Stream.concat(required.stream(), optional.stream()).flatMap(List::stream).map(Lecture::courseNumber).distinct().toList()).stream()
        .collect(Collectors.toMap(review -> review.courseNumber() + review.instructor(), review -> review.averageRating().doubleValue(), (a, b) -> a));
    List<List<Lecture>> plans = newPlanner(request.condition(), ratings).plan(required, optional);
    return plans.isEmpty()
        ? new WizardPlansResponse(List.of(), findProblems(List.copyOf(names.values()), required, optional, request.condition(), ratings))
        : new WizardPlansResponse(plans.stream().map(plan -> toPlan(plan, ratings)).toList(), List.of());
  }

  private TimetablePlanner newPlanner(WizardCondition condition, Map<String, Double> ratings) {
    return new TimetablePlanner(condition, lecture -> ratings.getOrDefault(lecture.courseNumber() + lecture.instructor(), NO_REVIEW_RATING));
  }

  private Student toStudent(UUID memberId, Curriculum curriculum, Term term) {
    Member member = memberService.getMember(memberId);
    String major = Optional.ofNullable(member.getMajor()).orElse("");
    String admissionYear = AdmissionYear.of(member.getStudentId());
    if (admissionYear.isEmpty()) {
      throw new CustomException(ErrorCode.STUDENT_ID_REQUIRED);
    }
    int entryYear = 2000 + Integer.parseInt(admissionYear);
    int grade = Optional.ofNullable(member.getGrade()).map(value -> value.replaceAll("\\D", "")).filter(value -> !value.isEmpty())
        .map(Integer::parseInt).orElse(1);
    // 지금 2학기면 다음 1학기에는 학년이 하나 오른다
    int nextGrade = term.year() > Term.at(LocalDate.now(SEOUL)).year() ? Math.min(grade + 1, 4) : grade;
    AcademicResponse.Result academic = academicService.getAcademic(memberId).result();
    Set<String> taken = new HashSet<>();
    if (academic != null) {
      // 지금 학기의 시간표를 다시 짤 때는 듣고 있는 과목도 넣을 수 있어야 한다
      Stream<CompletedCourse> completed = academic.semesters().stream().flatMap(semester -> semester.courses().stream())
          .filter(CompletedCourse::isEarned).filter(course -> course.term().compareTo(term) < 0);
      completed.forEach(course -> addTaken(taken, curriculum, course.courseNumber(), course.name()));
      if (academic.currentTerm() != null && academic.currentTerm().compareTo(term) < 0) {
        academic.currentCourses().forEach(course -> addTaken(taken, curriculum, course.courseNumber(), course.name()));
      }
    }
    List<RequiredGroup> groups = academic == null || academic.graduation() == null ? List.of() : academic.graduation().requiredGroups();
    return new Student(new LectureTarget(curriculum, major, curriculum.findMajor(major).orElse(null), entryYear, nextGrade),
        "10".equals(term.code()) ? 1 : 2, groups, taken, !groups.isEmpty());
  }

  private void addTaken(Set<String> taken, Curriculum curriculum, String courseNumber, String name) {
    taken.addAll(List.of(courseNumber, name, curriculum.currentName(name)));
  }

  // 학교의 졸업요건자가진단에서 아직 듣지 않은 필수과목. 고를 수 있는 묶음이면 미리 고르지 않는다
  private void addSchoolRequirements(Student student, Curriculum curriculum, List<Course> handbook, Map<String, List<Lecture>> open,
      Map<String, WizardResponse.Course> required, Map<String, WizardResponse.Course> suggested) {
    for (RequiredGroup group : student.groups()) {
      List<RequiredCourse> left = group.courses().stream().filter(course -> !student.hasTaken(course.courseNumber(), course.name())).toList();
      long need = group.requiredCount() - (group.courses().size() - left.size());
      if (need <= 0) {
        continue;
      }
      String category = CATEGORY_NAMES.getOrDefault(group.category(), group.category());
      for (RequiredCourse course : left) {
        findOpen(open, curriculum.currentName(course.name())).ifPresent(lecture -> {
          Optional<Course> planned = handbook.stream().filter(it -> curriculum.currentName(it.course()).equals(lecture.name())).findFirst();
          boolean isLater = planned.filter(it -> it.fromGrade() > student.target().grade()).isPresent();
          String reason = planned.map(it -> describe(it, student)).orElse("졸업 전에 꼭 들어야 해요");
          if (left.size() == need && !isLater) {
            required.putIfAbsent(lecture.name(), toCourse(lecture, reason));
          } else if (!isLater) {
            suggested.putIfAbsent(lecture.name(), toCourse(lecture, "%s %d과목 가운데 %d과목을 더 들어요".formatted(category, left.size(), need)));
          }
        });
      }
    }
  }

  // 무엇을 들었는지 모르므로 이번 학년과 학기에 듣는 과목만 미리 고르고, 앞에서 들었을 과목은 제안만 한다
  private void addHandbookCourses(Student student, Curriculum curriculum, List<Course> handbook, Map<String, List<Lecture>> open,
      Map<String, WizardResponse.Course> required, Map<String, WizardResponse.Course> suggested) {
    int grade = student.target().grade();
    for (Course course : handbook) {
      boolean isNow = grade >= course.fromGrade() && grade <= course.toGrade()
          && (course.semester() == 0 || course.semester() == student.semester());
      boolean isPast = course.fromGrade() < grade || course.fromGrade() == grade && course.semester() < student.semester();
      findOpen(open, curriculum.currentName(course.course())).ifPresent(lecture -> {
        if (isNow && course.pick() == null && course.fromGrade() == course.toGrade()) {
          required.putIfAbsent(lecture.name(), toCourse(lecture, describe(course, student)));
        } else if (isNow || isPast) {
          suggested.putIfAbsent(lecture.name(), toCourse(lecture, describe(course, student)));
        }
      });
    }
  }

  private void addMajorCourses(Student student, Map<String, List<Lecture>> open, Map<String, WizardResponse.Course> required,
      Map<String, WizardResponse.Course> suggested) {
    int grade = student.target().grade();
    List<Lecture> mine = open.values().stream().map(List::getFirst)
        .filter(lecture -> !lecture.gradeLevel().isEmpty() && Integer.parseInt(lecture.gradeLevel()) <= grade)
        .sorted(Comparator.comparing(Lecture::gradeLevel).reversed().thenComparing(Lecture::name)).toList();
    mine.stream().filter(lecture -> "전필".equals(lecture.category())).forEach(lecture -> {
      String reason = "전공필수 · %s학년 과목이에요".formatted(lecture.gradeLevel());
      (Integer.parseInt(lecture.gradeLevel()) == grade ? required : suggested).putIfAbsent(lecture.name(), toCourse(lecture, reason));
    });
    mine.stream().filter(lecture -> "전선".equals(lecture.category())).limit(SUGGESTION_PER_KIND).forEach(lecture ->
        suggested.putIfAbsent(lecture.name(), toCourse(lecture, "전공선택 · %s학년 과목이에요".formatted(lecture.gradeLevel()))));
  }

  // 졸업요건자가진단에 균형교양이 있으면 이미 넣었다
  private void addBalanced(Student student, Curriculum curriculum, Map<String, List<Lecture>> open, Map<String, WizardResponse.Course> suggested) {
    LectureTarget target = student.target();
    if (target.major() == null || student.groups().stream().anyMatch(group -> "균필".equals(group.category()))) {
      return;
    }
    curriculum.findBalanced(target.entryYear()).filter(it -> it.fromGrade() <= target.grade()).ifPresent(balanced -> {
      Set<String> areas = balanced.areas().stream().filter(area -> !area.own().contains(target.major().group())).map(Area::name)
          .collect(Collectors.toSet());
      open.values().stream().map(List::getFirst)
          .filter(lecture -> "균필".equals(lecture.category()) && areas.contains(lecture.area()))
          .limit(SUGGESTION_PER_KIND).forEach(lecture -> suggested.putIfAbsent(lecture.name(), toCourse(lecture,
              "균형교양 · %s 영역이에요 (수강편람 %d쪽)".formatted(lecture.area(), balanced.page()))));
    });
  }

  // 한 학기에 다 들을 수 없는 만큼은 고르지 않고 제안으로 옮긴다
  private void moveOverLimit(Map<String, WizardResponse.Course> required, Map<String, WizardResponse.Course> suggested) {
    BigDecimal sum = BigDecimal.ZERO;
    for (Map.Entry<String, WizardResponse.Course> entry : List.copyOf(required.entrySet())) {
      sum = sum.add(entry.getValue().credits());
      if (sum.compareTo(BigDecimal.valueOf(REQUIRED_CREDIT_LIMIT)) > 0) {
        required.remove(entry.getKey());
        suggested.put(entry.getKey(), entry.getValue());
        sum = sum.subtract(entry.getValue().credits());
      }
    }
  }

  private Optional<Lecture> findOpen(Map<String, List<Lecture>> open, String name) {
    return Optional.ofNullable(open.get(name)).map(List::getFirst);
  }

  private String describe(Course course, Student student) {
    String when = course.fromGrade() != course.toGrade() ? "%d~%d학년에".formatted(course.fromGrade(), course.toGrade())
        : course.semester() == 0 ? "%d학년에".formatted(course.fromGrade())
        : "%d학년 %d학기에".formatted(course.fromGrade(), course.semester());
    return "%s · %d학번은 %s 들어요 (수강편람 %d쪽)".formatted(course.category(), student.target().entryYear() % 100, when, course.page());
  }

  private WizardResponse.Course toCourse(Lecture lecture, String reason) {
    return new WizardResponse.Course(lecture.courseNumber(), lecture.name(), lecture.credits(),
        CATEGORY_NAMES.getOrDefault(lecture.category(), lecture.category()), reason);
  }

  private List<Lecture> findByName(List<Lecture> all, String name, List<String> unsupported) {
    String wanted = name.replaceAll("\\s", "");
    Optional<Lecture> found = all.stream().filter(lecture -> lecture.name().replaceAll("\\s", "").contains(wanted))
        .min(Comparator.comparingInt(lecture -> lecture.name().length()));
    if (wanted.isEmpty() || found.isEmpty()) {
      unsupported.add("%s: 이번 학기 개설 강의에서 찾지 못했어요.".formatted(name));
      return List.of();
    }
    return List.of(found.get());
  }

  // 학과마다 따로 올라온 같은 분반은 하나만 남긴다. 직접 고른 다른 학과의 과목은 내가 들을 수 있는 분반이 없으면 모두 본다
  private List<Lecture> toSections(List<Lecture> lectures, LectureTarget target) {
    List<Lecture> open = lectures.stream().filter(target::canTake).toList();
    boolean isOtherMajor = lectures.stream().noneMatch(lecture -> target.isMine(lecture.department()));
    return List.copyOf((open.isEmpty() && isOtherMajor ? lectures : open).stream()
        .sorted(Comparator.comparing(lecture -> !target.isMine(lecture.department())))
        .collect(Collectors.toMap(lecture -> List.of(lecture.section(), lecture.instructor(), lecture.slots()), Function.identity(),
            (first, same) -> first, LinkedHashMap::new)).values());
  }

  // 과목 하나가 문제인지, 조건 하나가 문제인지, 과목끼리 겹치는지 차례로 찾는다
  private List<String> findProblems(List<String> names, List<List<Lecture>> required, List<List<Lecture>> optional,
      WizardCondition condition, Map<String, Double> ratings) {
    if (required.isEmpty()) {
      return List.of("넣을 과목을 하나 이상 골라 주세요. 남는 학점을 추천 과목으로 채울 수도 있어요.");
    }
    List<String> problems = new ArrayList<>();
    for (int i = 0; i < names.size(); i++) {
      List<Lecture> sections = required.get(i);
      if (sections.stream().allMatch(lecture -> lecture.slots().isEmpty() && lecture.onlineType().isEmpty())) {
        problems.add(sections.isEmpty() ? "%s: 내가 들을 수 있는 분반이 없어요.".formatted(names.get(i))
            : "%s: 아직 시간이 정해지지 않았어요.".formatted(names.get(i)));
      }
    }
    if (!problems.isEmpty()) {
      return problems;
    }
    String shortage = "고른 과목만으로는 %d학점을 채울 수 없어요. 과목을 더하거나 학점을 낮춰 주세요.".formatted(condition.minCredits());
    if (newPlanner(condition, ratings).isPossible(required)) {
      return List.of(shortage);
    }
    BigDecimal credits = required.stream().map(sections -> sections.getFirst().credits()).reduce(BigDecimal.ZERO, BigDecimal::add);
    if (credits.compareTo(BigDecimal.valueOf(condition.maxCredits())) > 0) {
      return List.of("고른 과목이 %s학점이라 %d학점을 넘어요. 과목을 빼거나 학점을 높여 주세요.".formatted(credits.toPlainString(), condition.maxCredits()));
    }
    // 안내마다 그대로 했을 때 최소 학점까지 채우는지. 겹치지 않게 넣을 수도 없으면 안내하지 않는다
    Map<String, Boolean> hints = new LinkedHashMap<>();
    condition.relaxEach().stream().filter(relaxed -> newPlanner(relaxed.condition(), ratings).isPossible(required))
        .forEach(relaxed -> hints.put("'%s' 조건을 빼면 만들 수 있어요.".formatted(relaxed.label()),
            !newPlanner(relaxed.condition(), ratings).plan(required, optional).isEmpty()));
    if (hints.isEmpty()) {
      for (int i = 0; i < names.size(); i++) {
        List<List<Lecture>> others = new ArrayList<>(required);
        others.remove(i);
        if (newPlanner(condition, ratings).isPossible(others)) {
          hints.put("%s 과목을 빼면 만들 수 있어요.".formatted(names.get(i)), !newPlanner(condition, ratings).plan(others, optional).isEmpty());
        }
      }
    }
    if (hints.isEmpty()) {
      return List.of("고른 과목과 조건을 함께 지킬 수 없어요. 조건을 두 개 이상 빼 보세요.");
    }
    return hints.containsValue(true) ? hints.keySet().stream().filter(hints::get).toList()
        : Stream.concat(hints.keySet().stream(), Stream.of(shortage)).toList();
  }

  private Plan toPlan(List<Lecture> plan, Map<String, Double> ratings) {
    Map<String, List<Slot>> days = TimetablePlanner.byDay(plan);
    List<String> free = WEEKDAYS.stream().filter(day -> !days.containsKey(day)).toList();
    String first = days.values().stream().map(slots -> slots.getFirst().start()).min(Comparator.naturalOrder()).orElse(null);
    String longest = null;
    int longestGap = 0;
    for (String day : WEEKDAYS) {
      List<Slot> slots = days.getOrDefault(day, List.of());
      for (int i = 1; i < slots.size(); i++) {
        int gap = TimetablePlanner.minutes(slots.get(i).start()) - TimetablePlanner.minutes(slots.get(i - 1).end());
        if (gap >= 60 && gap > longestGap) {
          longestGap = gap;
          longest = "%s요일 %s부터 %s까지 비어요.".formatted(day, slots.get(i - 1).end(), slots.get(i).start());
        }
      }
    }
    double[] rated = plan.stream().map(lecture -> ratings.get(lecture.courseNumber() + lecture.instructor()))
        .filter(Objects::nonNull).mapToDouble(Double::doubleValue).toArray();
    return new Plan(plan, TimetablePlanner.credits(plan),
        free.isEmpty() ? "주 5일 수업이에요" : "%s요일이 비어요".formatted(String.join(", ", free)),
        longest == null ? "수업 사이에 한 시간 넘게 비는 날이 없어요." : "가장 길게는 " + longest, first,
        rated.length == 0 ? null : BigDecimal.valueOf(DoubleStream.of(rated).average().orElseThrow()).setScale(1, RoundingMode.HALF_UP));
  }
}
