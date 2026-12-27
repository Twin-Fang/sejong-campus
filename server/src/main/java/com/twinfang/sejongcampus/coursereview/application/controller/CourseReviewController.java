package com.twinfang.sejongcampus.coursereview.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.request.CourseReviewRequest;
import com.twinfang.sejongcampus.coursereview.application.dto.request.ReviewReportRequest;
import com.twinfang.sejongcampus.coursereview.application.dto.response.CourseOverviewResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.CourseRatingResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.CourseReviewResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.CourseSummaryResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.WritableCoursesResponse;
import com.twinfang.sejongcampus.coursereview.application.service.CourseOverviewService;
import com.twinfang.sejongcampus.coursereview.application.service.CourseReviewService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/course-reviews")
@RequiredArgsConstructor
public class CourseReviewController {

  private final CourseReviewService reviewService;
  private final CourseOverviewService overviewService;

  @GetMapping("/courses")
  public PagedModel<CourseSummaryResponse> getCourses(@RequestParam(defaultValue = "") @Size(max = 100) String query,
      @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(reviewService.getCourses(query, page));
  }

  @GetMapping
  public PagedModel<CourseReviewResponse> getReviews(@AuthenticationPrincipal Jwt jwt, @RequestParam String courseNumber,
      @RequestParam String instructor, @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(reviewService.getReviews(courseNumber, instructor, memberId(jwt), page));
  }

  @GetMapping("/summary")
  public CourseRatingResponse getRating(@RequestParam String courseNumber, @RequestParam String instructor) {
    return reviewService.getRating(courseNumber, instructor);
  }

  @GetMapping("/recent")
  public PagedModel<CourseReviewResponse> getRecentReviews(@AuthenticationPrincipal Jwt jwt, @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(reviewService.getRecentReviews(memberId(jwt), page));
  }

  @GetMapping("/overview")
  public CourseOverviewResponse getOverview(@RequestParam String courseNumber) {
    return overviewService.getOverview(courseNumber);
  }

  @GetMapping("/mine")
  public List<CourseReviewResponse> getMyReviews(@AuthenticationPrincipal Jwt jwt) {
    return reviewService.getMyReviews(memberId(jwt));
  }

  @GetMapping("/writable")
  public WritableCoursesResponse getWritableCourses(@AuthenticationPrincipal Jwt jwt) {
    return reviewService.getWritableCourses(memberId(jwt));
  }

  @GetMapping("/writable/{courseNumber}/instructors")
  public List<String> getInstructors(@AuthenticationPrincipal Jwt jwt, @PathVariable String courseNumber) {
    return reviewService.getInstructors(memberId(jwt), courseNumber);
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody CourseReviewRequest request) {
    return new CreatedResponse(reviewService.create(memberId(jwt), request));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody CourseReviewRequest request) {
    reviewService.update(memberId(jwt), id, request);
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    reviewService.delete(memberId(jwt), id);
  }

  @PutMapping("/{id}/like")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void like(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    reviewService.like(memberId(jwt), id);
  }

  @DeleteMapping("/{id}/like")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unlike(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    reviewService.unlike(memberId(jwt), id);
  }

  @PostMapping("/{id}/reports")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ReviewReportRequest request) {
    reviewService.report(memberId(jwt), id, request.reason());
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
