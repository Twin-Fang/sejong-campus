package com.twinfang.sejongcampus.appadmin.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.appadmin.application.dto.request.AppAdminCandidateRequest;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppAdminCandidateResponse;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppAdminResponse;
import com.twinfang.sejongcampus.appadmin.application.service.AppAdminService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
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
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

// 앱에서 관리자를 늘릴 수 없게 웹 관리자만 쓴다
@RestController
@RequestMapping("/api/admin/app-admins")
@RequiredArgsConstructor
public class AdminAppAdminController {

  private final AppAdminService appAdminService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public List<AppAdminResponse> getAdmins() {
    return appAdminService.getAdmins();
  }

  // 학번이 접속 로그에 남지 않게 주소가 아니라 본문으로 받는다
  @PostMapping("/candidate")
  public AppAdminCandidateResponse findCandidate(@Valid @RequestBody AppAdminCandidateRequest request) {
    return appAdminService.findCandidate(request.studentId());
  }

  @PutMapping("/{memberId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void register(@PathVariable UUID memberId, @AuthenticationPrincipal Jwt jwt) {
    appAdminService.register(memberId, adminAuthService.displayName(jwt.getSubject()));
  }

  @DeleteMapping("/{memberId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void remove(@PathVariable UUID memberId, @AuthenticationPrincipal Jwt jwt) {
    appAdminService.remove(memberId, adminAuthService.displayName(jwt.getSubject()));
  }
}
