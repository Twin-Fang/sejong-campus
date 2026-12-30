package com.twinfang.sejongcampus.review.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.notice.application.dto.request.NoticeCorrectionRequest;
import com.twinfang.sejongcampus.notice.application.service.NoticeService;
import com.twinfang.sejongcampus.review.application.dto.request.ReviewStatusRequest;
import com.twinfang.sejongcampus.review.application.dto.response.NoticeReviewResponse;
import com.twinfang.sejongcampus.review.application.service.NoticeReviewService;
import com.twinfang.sejongcampus.review.core.ReviewStatus;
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
@RequestMapping("/api/admin")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.NOTICE_REVIEW)
public class AdminNoticeReviewController {

  private final NoticeReviewService noticeReviewService;
  private final NoticeService noticeService;
  private final AdminAuthService adminAuthService;

  @GetMapping("/notice-reviews")
  public PagedModel<NoticeReviewResponse> getReviews(
      @RequestParam(defaultValue = "OPEN") ReviewStatus status,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) int size) {
    return new PagedModel<>(noticeReviewService.getReviews(status, page, size));
  }

  @PutMapping("/notice-reviews/{id}/status")
  public NoticeReviewResponse changeStatus(@PathVariable UUID id, @Valid @RequestBody ReviewStatusRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return noticeReviewService.changeStatus(id, request.status(), adminAuthService.displayName(jwt.getSubject()));
  }

  @PutMapping("/notices/{id}/correction")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void correct(@PathVariable UUID id, @Valid @RequestBody NoticeCorrectionRequest request, @AuthenticationPrincipal Jwt jwt) {
    noticeService.correct(id, request, adminAuthService.displayName(jwt.getSubject()));
  }
}
