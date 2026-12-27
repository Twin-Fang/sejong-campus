package com.twinfang.sejongcampus.academic.application.service;

import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.CourseState;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.GraduationResult;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.RequiredCourse;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.RequiredGroup;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.Result;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.Semester;
import com.twinfang.sejongcampus.academic.application.dto.response.NextCoursesResponse;
import com.twinfang.sejongcampus.academic.application.dto.response.NextCoursesResponse.OfferedCourse;
import com.twinfang.sejongcampus.academic.core.AcademicData;
import com.twinfang.sejongcampus.academic.core.AcademicData.CompletedCourse;
import com.twinfang.sejongcampus.academic.core.AcademicData.CurrentCourse;
import com.twinfang.sejongcampus.academic.core.AcademicStanding;
import com.twinfang.sejongcampus.academic.core.Graduation.Credit;
import com.twinfang.sejongcampus.academic.core.GraduationPlan;
import com.twinfang.sejongcampus.academic.core.OfferedSection;
import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.academic.infrastructure.client.OfferedCourseReader;
import com.twinfang.sejongcampus.academic.infrastructure.entity.AcademicRecord;
import com.twinfang.sejongcampus.academic.infrastructure.repository.AcademicRecordRepository;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import java.util.TreeMap;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class AcademicService {

  // 평점 평균에는 F를 넣고 P와 NP를 뺀다
  private static final Set<String> UNGRADED = Set.of("P", "NP");
  // 졸업 요건의 항목과 수강 내역의 이수구분. 학교 표기를 확인하지 못한 전공기초와 복수전공, 연계전공은 맞추지 않는다
  private static final Map<String, String> MAJOR_CATEGORIES = Map.of("전공필수", "전필", "전공선택", "전선");
  private static final String TOTAL_CREDIT = "총학점";
  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final MemberService memberService;
  private final AcademicRecordRepository academicRecordRepository;
  private final OfferedCourseReader offeredCourseReader;

  @Transactional
  public void consent(UUID memberId) {
    memberService.getMember(memberId);
    if (!academicRecordRepository.existsById(memberId)) {
      academicRecordRepository.save(new AcademicRecord(memberId));
    }
  }

  @Transactional
  public void withdrawConsent(UUID memberId) {
    academicRecordRepository.deleteById(memberId);
  }

  // 동의한 회원이고, 받은 적이 없거나 받은 지 fresh가 지났는지
  @Transactional(readOnly = true)
  public boolean isStale(UUID memberId, Duration fresh) {
    return academicRecordRepository.findById(memberId)
        .filter(found -> found.getFetchedAt() == null || found.getFetchedAt().plus(fresh).isBefore(Instant.now())).isPresent();
  }

  // 받는 사이에 탈퇴했거나 동의를 철회한 회원이면 버린다
  @Transactional
  public void save(UUID memberId, AcademicData data) {
    academicRecordRepository.findById(memberId).ifPresent(found -> found.update(data));
  }

  // 만드는 사이에 탈퇴한 회원이면 버린다
  @Transactional
  public void savePlan(UUID memberId, GraduationPlan plan) {
    academicRecordRepository.findById(memberId).ifPresent(found -> found.updatePlan(plan));
  }

  @Transactional(readOnly = true)
  public Optional<GraduationPlan> findPlan(UUID memberId) {
    return academicRecordRepository.findById(memberId).map(AcademicRecord::getPlan);
  }

  @Transactional(readOnly = true)
  public AcademicResponse getAcademic(UUID memberId) {
    AcademicRecord found = academicRecordRepository.findById(memberId).orElse(null);
    if (found == null || found.getData() == null) {
      return new AcademicResponse(found != null, null);
    }
    AcademicData data = found.getData();
    return new AcademicResponse(true, new Result(
        data.summary(), toSemesters(data.completedCourses()), data.currentTerm(), data.currentCourses(),
        toGraduation(data), found.getFetchedAt()));
  }

  // 학교에 물어보는 동안 DB 연결을 잡지 않도록 트랜잭션으로 묶지 않는다
  public NextCoursesResponse getNextCourses(UUID memberId) {
    AcademicData data = academicRecordRepository.findById(memberId).map(AcademicRecord::getData).orElse(null);
    GraduationResult graduation = data == null ? null : toGraduation(data);
    if (graduation == null) {
      return new NextCoursesResponse(null, List.of());
    }
    Term next = Term.at(LocalDate.now(SEOUL)).nextRegular();
    Map<String, List<OfferedSection>> offered = offeredCourseReader.getSections(next);
    if (offered.isEmpty()) {
      return new NextCoursesResponse(null, List.of());
    }
    String major = memberService.getMember(memberId).getMajor();
    return new NextCoursesResponse(next, graduation.requiredGroups().stream()
        .flatMap(group -> group.courses().stream())
        .filter(course -> course.state() == CourseState.NOT_TAKEN)
        .map(RequiredCourse::courseNumber).distinct()
        .filter(offered::containsKey)
        .map(number -> new OfferedCourse(number, mineFirst(offered.get(number), major))).toList());
  }

  // 동의하지 않았거나 아직 받지 못한 회원은 모든 값이 비어 있다
  @Transactional(readOnly = true)
  public AcademicStanding getStanding(UUID memberId) {
    return academicRecordRepository.findById(memberId)
        .map(AcademicRecord::getData)
        .map(data -> AcademicStanding.of(data, Term.at(LocalDate.now(SEOUL))))
        .orElse(AcademicStanding.UNKNOWN);
  }

  private List<OfferedSection> mineFirst(List<OfferedSection> sections, String major) {
    return sections.stream().sorted(Comparator.comparing(section -> !section.department().equals(major))).toList();
  }

  private GraduationResult toGraduation(AcademicData data) {
    if (data.graduation() == null) {
      return null;
    }
    Set<String> done = data.completedCourses().stream().filter(CompletedCourse::isEarned)
        .map(CompletedCourse::courseNumber).collect(Collectors.toSet());
    Set<String> taking = data.currentCourses().stream().map(CurrentCourse::courseNumber).collect(Collectors.toSet());
    return new GraduationResult(toCredits(data), data.graduation().certifications(),
        data.graduation().requiredGroups().stream()
            .map(group -> new RequiredGroup(group.category(), group.requiredCount(), group.courses().stream()
                .map(course -> new RequiredCourse(course.courseNumber(), course.name(),
                    done.contains(course.courseNumber()) ? CourseState.DONE
                        : taking.contains(course.courseNumber()) ? CourseState.TAKING : CourseState.NOT_TAKEN))
                .toList()))
            .toList());
  }

  // 학교는 지금 듣는 과목도 이수 학점에 넣어서 준다. 성적이 나온 과목까지만 남긴다
  private List<Credit> toCredits(AcademicData data) {
    List<CompletedCourse> graded = data.completedCourses().stream().filter(course -> !course.grade().isBlank()).toList();
    // 재수강은 전에 딴 학점이 그대로 있어서 빼지 않는다
    Set<String> counted = graded.stream()
        .filter(course -> course.isEarned() || course.term().compareTo(data.currentTerm()) == 0)
        .map(CompletedCourse::courseNumber).collect(Collectors.toSet());
    List<CurrentCourse> ungraded = data.currentCourses().stream()
        .filter(course -> !counted.contains(course.courseNumber())).toList();
    return data.graduation().credits().stream().map(credit -> {
      if (TOTAL_CREDIT.equals(credit.name())) {
        BigDecimal earned = data.summary().earnedCredits();
        return earned == null ? credit : credit.withEarned(earned);
      }
      String category = MAJOR_CATEGORIES.get(credit.name());
      return category == null ? credit : credit.withEarned(ungraded.stream()
          .filter(course -> category.equals(course.category()))
          .map(CurrentCourse::credits).filter(Objects::nonNull)
          .reduce(credit.earned(), BigDecimal::subtract).max(BigDecimal.ZERO));
    }).toList();
  }

  private List<Semester> toSemesters(List<CompletedCourse> courses) {
    return courses.stream()
        .collect(Collectors.groupingBy(
            CompletedCourse::term, () -> new TreeMap<Term, List<CompletedCourse>>(Comparator.reverseOrder()), Collectors.toList()))
        .entrySet().stream()
        .map(entry -> new Semester(entry.getKey(), averageGrade(entry.getValue()),
            sumCredits(entry.getValue().stream().filter(CompletedCourse::isEarned).toList()), entry.getValue()))
        .toList();
  }

  private BigDecimal averageGrade(List<CompletedCourse> courses) {
    List<CompletedCourse> graded = courses.stream()
        .filter(course -> !UNGRADED.contains(course.grade()) && course.gradePoint() != null).toList();
    BigDecimal credits = sumCredits(graded);
    if (credits.signum() == 0) {
      return null;
    }
    return graded.stream().map(course -> course.gradePoint().multiply(course.credits()))
        .reduce(BigDecimal.ZERO, BigDecimal::add).divide(credits, 2, RoundingMode.HALF_UP);
  }

  private BigDecimal sumCredits(List<CompletedCourse> courses) {
    return courses.stream().map(CompletedCourse::credits).reduce(BigDecimal.ZERO, BigDecimal::add);
  }
}
