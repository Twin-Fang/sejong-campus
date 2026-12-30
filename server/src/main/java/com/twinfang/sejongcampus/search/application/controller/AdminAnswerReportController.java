package com.twinfang.sejongcampus.search.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.search.application.dto.request.AnswerReportStatusRequest;
import com.twinfang.sejongcampus.search.application.dto.response.AnswerReportResponse;
import com.twinfang.sejongcampus.search.application.service.AnswerReportService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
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
@RequestMapping("/api/admin/answer-reports")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.ANSWER_REPORT)
public class AdminAnswerReportController {

  private final AnswerReportService answerReportService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public PagedModel<AnswerReportResponse> getReports(
      @RequestParam(defaultValue = "true") boolean open,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(answerReportService.getReports(open, page, size));
  }

  // id는 신고한 답변의 질문 기록 ID다
  @PutMapping("/{id}/status")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeStatus(@PathVariable UUID id, @Valid @RequestBody AnswerReportStatusRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    answerReportService.changeStatus(id, request.status(), adminAuthService.displayName(jwt.getSubject()));
  }
}
