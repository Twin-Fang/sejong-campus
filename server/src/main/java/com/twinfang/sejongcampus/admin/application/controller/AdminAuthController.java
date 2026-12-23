package com.twinfang.sejongcampus.admin.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.request.AdminLoginRequest;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminResponse;
import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.application.service.AdminSession;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin")
@RequiredArgsConstructor
public class AdminAuthController {

  private final AdminAuthService adminAuthService;
  private final AdminSession adminSession;

  @PostMapping("/auth/login")
  public ResponseEntity<Void> login(@Valid @RequestBody AdminLoginRequest request, HttpServletRequest httpRequest) {
    adminAuthService.authenticate(request.username(), request.password(), httpRequest.getRemoteAddr());
    return withCookie(adminSession.issueCookie(request.username()));
  }

  @PostMapping("/auth/logout")
  public ResponseEntity<Void> logout() {
    return withCookie(adminSession.expireCookie());
  }

  @GetMapping("/me")
  public AdminResponse getMe(@AuthenticationPrincipal Jwt jwt) {
    return new AdminResponse(jwt.getSubject());
  }

  private ResponseEntity<Void> withCookie(String cookie) {
    return ResponseEntity.noContent().header(HttpHeaders.SET_COOKIE, cookie).build();
  }
}
