package com.twinfang.sejongcampus.coursereview.application.service;

import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse;
import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.coursereview.application.dto.request.CourseReviewRequest;
import com.twinfang.sejongcampus.coursereview.application.dto.response.CourseReviewResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.CourseSummaryResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.ReportedReviewResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.WritableCoursesResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.WritableCoursesResponse.TakenCourse;
import com.twinfang.sejongcampus.coursereview.core.ReviewModeration;
import com.twinfang.sejongcampus.coursereview.infrastructure.repository.CourseReviewRepository;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import com.twinfang.sejongcampus.timetable.infrastructure.client.LectureReader;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class CourseReviewService {

  private static final int PAGE_SIZE = 20;

  private final CourseReviewRepository reviewRepository;
  private final AcademicService academicService;
  private final LectureReader lectureReader;
  private final CreditService creditService;

  private record Taken(String name, Term term) {
  }

  public Page<CourseSummaryResponse> getCourses(String query, int page) {
    return reviewRepository.findCourses(query.replaceAll("\\s", "").toLowerCase(Locale.ROOT), PageRequest.of(page, PAGE_SIZE));
  }

  public Page<CourseReviewResponse> getReviews(String courseNumber, String instructor, UUID memberId, int page) {
    return reviewRepository.findByCourse(courseNumber, instructor, memberId, PageRequest.of(page, PAGE_SIZE));
  }

  public List<CourseReviewResponse> getMyReviews(UUID memberId) {
    return reviewRepository.findMine(memberId);
  }

  public WritableCoursesResponse getWritableCourses(UUID memberId) {
    if (academicService.getAcademic(memberId).result() == null) {
      return new WritableCoursesResponse(false, List.of());
    }
    Set<String> reviewed = reviewRepository.findReviewedCourseNumbers(memberId);
    return new WritableCoursesResponse(true, findTaken(memberId).entrySet().stream()
        .map(entry -> new TakenCourse(entry.getKey(), entry.getValue().name(),
            entry.getValue().term().year() + "년 " + entry.getValue().term().name(), reviewed.contains(entry.getKey())))
        .toList());
  }

  // 이수 내역에는 교수가 없어서 그 학기에 열린 분반의 교수 가운데 고르게 한다. 학교에서 받지 못하면 비어 있다
  public List<String> getInstructors(UUID memberId, String courseNumber) {
    Term term = requireTaken(memberId, courseNumber).term();
    return lectureReader.getLectures(term).stream()
        .filter(lecture -> lecture.courseNumber().equals(courseNumber))
        .map(Lecture::instructor)
        .filter(instructor -> !instructor.isBlank())
        .distinct().sorted().toList();
  }

  @Transactional
  public UUID create(UUID memberId, CourseReviewRequest request) {
    String name = requireTaken(memberId, request.courseNumber()).name();
    checkInstructor(memberId, request);
    UUID id = reviewRepository.create(memberId, name, request)
        .orElseThrow(() -> new CustomException(ErrorCode.REVIEW_ALREADY_WRITTEN));
    creditService.reward(memberId, CreditHistoryType.REVIEW, rewardKey(request.courseNumber()), name);
    return id;
  }

  @Transactional
  public void update(UUID memberId, UUID id, CourseReviewRequest request) {
    CourseReviewResponse review = findMine(memberId, id);
    if (!review.courseNumber().equals(request.courseNumber())) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    if (!review.instructor().equals(request.instructor())) {
      checkInstructor(memberId, request);
    }
    reviewRepository.update(id, request);
  }

  @Transactional
  public void delete(UUID memberId, UUID id) {
    CourseReviewResponse review = findMine(memberId, id);
    if (reviewRepository.delete(id)) {
      creditService.takeBack(memberId, CreditHistoryType.REVIEW_DELETED, rewardKey(review.courseNumber()), review.courseName());
    }
  }

  @Transactional
  public void like(UUID memberId, UUID id) {
    findOthers(memberId, id);
    if (reviewRepository.like(id, memberId)) {
      creditService.reward(reviewRepository.findAuthorId(id), CreditHistoryType.LIKE, "like:review:" + id + ":" + memberId, null);
    }
  }

  public void unlike(UUID memberId, UUID id) {
    reviewRepository.unlike(id, memberId);
  }

  public void report(UUID memberId, UUID id, String reason) {
    findOthers(memberId, id);
    reviewRepository.report(id, memberId, reason.strip());
  }

  public Page<ReportedReviewResponse> getReported(boolean hidden, int page) {
    return reviewRepository.findReported(hidden, PageRequest.of(page, PAGE_SIZE));
  }

  @Transactional
  public void moderate(UUID id, ReviewModeration action, String admin) {
    if (action != ReviewModeration.DISMISS && !reviewRepository.setHidden(id, action == ReviewModeration.HIDE ? admin : null)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    reviewRepository.handleReports(id);
  }

  private void checkInstructor(UUID memberId, CourseReviewRequest request) {
    List<String> instructors = getInstructors(memberId, request.courseNumber());
    if (!instructors.isEmpty() && !instructors.contains(request.instructor().strip())) {
      throw new CustomException(ErrorCode.INVALID_INSTRUCTOR);
    }
  }

  private CourseReviewResponse findMine(UUID memberId, UUID id) {
    CourseReviewResponse review = find(memberId, id);
    if (!review.mine()) {
      throw new CustomException(ErrorCode.FORBIDDEN);
    }
    return review;
  }

  private void findOthers(UUID memberId, UUID id) {
    CourseReviewResponse review = find(memberId, id);
    if (review.hidden()) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    if (review.mine()) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
  }

  private CourseReviewResponse find(UUID memberId, UUID id) {
    return reviewRepository.findById(id, memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private Taken requireTaken(UUID memberId, String courseNumber) {
    Taken taken = findTaken(memberId).get(courseNumber);
    if (taken == null) {
      throw new CustomException(ErrorCode.COURSE_NOT_TAKEN);
    }
    return taken;
  }

  // 지금 듣는 과목과 최근 학기부터 넣는다. 다시 들은 과목은 최근 학기만 남는다
  private Map<String, Taken> findTaken(UUID memberId) {
    AcademicResponse.Result result = academicService.getAcademic(memberId).result();
    Map<String, Taken> taken = new LinkedHashMap<>();
    if (result != null) {
      Stream.concat(
          result.currentCourses().stream().map(course -> Map.entry(course.courseNumber(), new Taken(course.name(), result.currentTerm()))),
          result.semesters().stream().flatMap(semester -> semester.courses().stream()
              .map(course -> Map.entry(course.courseNumber(), new Taken(course.name(), course.term())))))
          .forEach(entry -> taken.putIfAbsent(entry.getKey(), entry.getValue()));
    }
    return taken;
  }

  private String rewardKey(String courseNumber) {
    return "review:" + courseNumber;
  }
}
