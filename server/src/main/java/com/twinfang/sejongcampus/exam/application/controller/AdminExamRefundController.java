package com.twinfang.sejongcampus.exam.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.exam.application.dto.request.ExamRefundDecisionRequest;
import com.twinfang.sejongcampus.exam.application.dto.response.ExamRefundResponse;
import com.twinfang.sejongcampus.exam.application.service.ExamRefundService;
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
@RequestMapping("/api/admin/exams/refunds")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.EXAM_REFUND)
public class AdminExamRefundController {

  private final ExamRefundService refundService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public PagedModel<ExamRefundResponse> getRequests(@RequestParam(defaultValue = "false") boolean handled,
      @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(refundService.getRequests(handled, page));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void decide(@PathVariable UUID id, @Valid @RequestBody ExamRefundDecisionRequest request, @AuthenticationPrincipal Jwt jwt) {
    refundService.decide(id, request.approved(), adminAuthService.displayName(jwt.getSubject()));
  }
}
