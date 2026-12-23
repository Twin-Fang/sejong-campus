package com.twinfang.sejongcampus.academic.application.service;

import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.Result;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.Semester;
import com.twinfang.sejongcampus.academic.core.AcademicData;
import com.twinfang.sejongcampus.academic.core.AcademicData.CompletedCourse;
import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.academic.infrastructure.entity.AcademicRecord;
import com.twinfang.sejongcampus.academic.infrastructure.repository.AcademicRecordRepository;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Comparator;
import java.util.List;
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

  // 평점 평균에는 F를 넣고 P와 NP를 뺀다. 취득 학점에는 F와 NP를 뺀다
  private static final Set<String> UNGRADED = Set.of("P", "NP");
  private static final Set<String> NOT_EARNED = Set.of("F", "FA", "NP");

  private final MemberService memberService;
  private final AcademicRecordRepository academicRecordRepository;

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

  @Transactional(readOnly = true)
  public boolean isConsented(UUID memberId) {
    return academicRecordRepository.existsById(memberId);
  }

  // 받는 사이에 탈퇴했거나 동의를 철회한 회원이면 버린다
  @Transactional
  public void save(UUID memberId, AcademicData data) {
    academicRecordRepository.findById(memberId).ifPresent(found -> found.update(data));
  }

  @Transactional(readOnly = true)
  public AcademicResponse getAcademic(UUID memberId) {
    AcademicRecord found = academicRecordRepository.findById(memberId).orElse(null);
    if (found == null || found.getData() == null) {
      return new AcademicResponse(found != null, null);
    }
    AcademicData data = found.getData();
    return new AcademicResponse(true, new Result(
        data.summary(), toSemesters(data.completedCourses()), data.currentTerm(), data.currentCourses(), found.getFetchedAt()));
  }

  private List<Semester> toSemesters(List<CompletedCourse> courses) {
    return courses.stream()
        .collect(Collectors.groupingBy(
            CompletedCourse::term, () -> new TreeMap<Term, List<CompletedCourse>>(Comparator.reverseOrder()), Collectors.toList()))
        .entrySet().stream()
        .map(entry -> new Semester(entry.getKey(), averageGrade(entry.getValue()),
            sumCredits(entry.getValue().stream().filter(course -> !NOT_EARNED.contains(course.grade())).toList()), entry.getValue()))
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
