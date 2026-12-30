package com.twinfang.sejongcampus.admin.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.request.LoginUnlockRequest;
import com.twinfang.sejongcampus.admin.application.dto.response.LoginUnlockResponse;
import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.application.service.AdminMemberService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequiredArgsConstructor
@AdminAccess(AdminPermission.LOGIN_UNLOCK)
public class AdminLoginUnlockController {

  private final AdminMemberService adminMemberService;
  private final AdminAuthService adminAuthService;

  // 학번이 접속 로그에 남지 않게 주소가 아니라 본문으로 받는다
  @PostMapping("/api/admin/login-unlock")
  public LoginUnlockResponse unlock(@Valid @RequestBody LoginUnlockRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return new LoginUnlockResponse(
        adminMemberService.unlockLogin(request.studentId(), adminAuthService.displayName(jwt.getSubject())));
  }
}
