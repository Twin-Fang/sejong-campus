package com.twinfang.sejongcampus.coursereview.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.coursereview.application.dto.request.ReviewModerationRequest;
import com.twinfang.sejongcampus.coursereview.application.dto.response.ReportedReviewResponse;
import com.twinfang.sejongcampus.coursereview.application.service.CourseReviewService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/course-reviews")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.COURSE_REVIEW)
public class AdminCourseReviewController {

  private final CourseReviewService reviewService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public PagedModel<ReportedReviewResponse> getReported(@RequestParam(defaultValue = "false") boolean hidden,
      @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(reviewService.getReported(hidden, page));
  }

  @PutMapping("/{id}/moderation")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void moderate(@PathVariable UUID id, @Valid @RequestBody ReviewModerationRequest request, @AuthenticationPrincipal Jwt jwt) {
    reviewService.moderate(id, request.action(), adminAuthService.displayName(jwt.getSubject()));
  }
}
