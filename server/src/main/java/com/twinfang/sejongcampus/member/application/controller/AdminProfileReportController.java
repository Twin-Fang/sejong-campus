package com.twinfang.sejongcampus.member.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.community.application.dto.request.ReportHandleRequest;
import com.twinfang.sejongcampus.member.application.dto.response.ReportedProfileResponse;
import com.twinfang.sejongcampus.member.application.service.ProfileReportService;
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
@RequestMapping("/api/admin/profile-reports")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.PROFILE_REPORT)
public class AdminProfileReportController {

  private final ProfileReportService profileReportService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public PagedModel<ReportedProfileResponse> getReports(
      @RequestParam(defaultValue = "true") boolean open,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(profileReportService.getReports(open, page, size));
  }

  @PutMapping("/{memberId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleReport(@PathVariable UUID memberId, @Valid @RequestBody ReportHandleRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    profileReportService.handle(memberId, request.action(), adminAuthService.displayName(jwt.getSubject()));
  }
}
