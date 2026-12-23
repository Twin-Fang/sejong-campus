package com.twinfang.sejongcampus.auth.application.controller;

import com.twinfang.sejongcampus.auth.application.dto.request.LoginRequest;
import com.twinfang.sejongcampus.auth.application.dto.request.LogoutRequest;
import com.twinfang.sejongcampus.auth.application.dto.request.SignupRequest;
import com.twinfang.sejongcampus.auth.application.dto.response.LoginResponse;
import com.twinfang.sejongcampus.auth.application.service.AuthService;
import com.twinfang.sejongcampus.auth.application.service.SessionCookie;
import com.twinfang.sejongcampus.member.core.PortalProfile;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.notification.application.service.PushService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

  private final AuthService authService;
  private final SessionCookie sessionCookie;
  private final PushService pushService;

  @PostMapping("/login")
  public ResponseEntity<LoginResponse> login(@Valid @RequestBody LoginRequest request, HttpServletRequest httpRequest) {
    PortalProfile profile =
        authService.authenticate(request.studentId(), request.password(), httpRequest.getRemoteAddr());
    return authService.findMember(profile, request.password())
        .map(member -> withSession(member).body(LoginResponse.loggedIn()))
        .orElseGet(() -> ResponseEntity.ok(
            LoginResponse.consentRequired(authService.issueSignupTicket(profile, request.password()))));
  }

  @PostMapping("/signup")
  public ResponseEntity<LoginResponse> signup(@Valid @RequestBody SignupRequest request) {
    return authService.signup(request)
        .map(member -> withSession(member).body(LoginResponse.loggedIn()))
        .orElseGet(() -> ResponseEntity.noContent().build());
  }

  @PostMapping("/logout")
  public ResponseEntity<Void> logout(@Valid @RequestBody(required = false) LogoutRequest request) {
    if (request != null) {
      pushService.removeDevice(request.deviceToken());
    }
    return ResponseEntity.noContent().header(HttpHeaders.SET_COOKIE, sessionCookie.expire()).build();
  }

  private ResponseEntity.BodyBuilder withSession(Member member) {
    return ResponseEntity.ok().header(HttpHeaders.SET_COOKIE, sessionCookie.issue(member.getId()));
  }
}
