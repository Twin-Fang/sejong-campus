package com.twinfang.sejongcampus.coursereview.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.coursealias.application.service.SearchQueryService;
import com.twinfang.sejongcampus.coursereview.application.dto.request.CourseReviewRequest;
import com.twinfang.sejongcampus.coursereview.application.dto.response.CourseReviewResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.CourseSummaryResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.ReportedReviewResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.WritableCoursesResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.WritableCoursesResponse.TakenCourse;
import com.twinfang.sejongcampus.coursereview.core.ReviewModeration;
import com.twinfang.sejongcampus.coursereview.infrastructure.repository.CourseReviewRepository.Written;
import com.twinfang.sejongcampus.coursereview.infrastructure.repository.CourseReviewRepository;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import java.util.List;
import java.util.Set;
import java.util.UUID;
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
  private final TakenCourseService takenCourseService;
  private final CommunityRestrictionService restrictionService;
  private final CreditService creditService;
  private final AdminActionRepository adminActionRepository;
  private final SearchQueryService searchQueryService;

  public Page<CourseSummaryResponse> getCourses(String query, int page) {
    return reviewRepository.findCourses(searchQueryService.parse(query), PageRequest.of(page, PAGE_SIZE));
  }

  public Page<CourseReviewResponse> getReviews(String courseNumber, String instructor, UUID memberId, int page) {
    return reviewRepository.findByCourse(courseNumber, instructor, memberId, PageRequest.of(page, PAGE_SIZE));
  }

  public List<CourseReviewResponse> getMyReviews(UUID memberId) {
    return reviewRepository.findMine(memberId);
  }

  public WritableCoursesResponse getWritableCourses(UUID memberId) {
    if (!takenCourseService.isReceived(memberId)) {
      return new WritableCoursesResponse(false, List.of());
    }
    Set<String> reviewed = reviewRepository.findReviewedCourseNumbers(memberId);
    return new WritableCoursesResponse(true, takenCourseService.findAll(memberId).entrySet().stream()
        .map(entry -> new TakenCourse(entry.getKey(), entry.getValue().name(), entry.getValue().termName(),
            reviewed.contains(entry.getKey())))
        .toList());
  }

  public List<String> getInstructors(UUID memberId, String courseNumber) {
    return takenCourseService.getInstructors(memberId, courseNumber);
  }

  @Transactional
  public UUID create(UUID memberId, CourseReviewRequest request) {
    restrictionService.requireWritable(memberId);
    String name = takenCourseService.require(memberId, request.courseNumber()).name();
    takenCourseService.checkInstructor(memberId, request.courseNumber(), request.instructor());
    UUID id = reviewRepository.create(memberId, name, request)
        .orElseThrow(() -> new CustomException(ErrorCode.REVIEW_ALREADY_WRITTEN));
    creditService.reward(memberId, CreditHistoryType.REVIEW, rewardKey(request.courseNumber()), name);
    return id;
  }

  @Transactional
  public void update(UUID memberId, UUID id, CourseReviewRequest request) {
    restrictionService.requireWritable(memberId);
    CourseReviewResponse review = findMine(memberId, id);
    if (!review.courseNumber().equals(request.courseNumber())) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    if (!review.instructor().equals(request.instructor())) {
      takenCourseService.checkInstructor(memberId, request.courseNumber(), request.instructor());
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
    Written written = reviewRepository.findWritten(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (action != ReviewModeration.DISMISS) {
      reviewRepository.setHidden(id, action == ReviewModeration.HIDE ? admin : null);
    }
    reviewRepository.handleReports(id);
    adminActionRepository.insert(admin, AdminActionType.valueOf("COURSE_REVIEW_" + action), written.studentId(), written.courseName());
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

  private String rewardKey(String courseNumber) {
    return "review:" + courseNumber;
  }
}
