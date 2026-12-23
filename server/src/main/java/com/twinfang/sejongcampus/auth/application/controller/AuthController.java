package com.twinfang.sejongcampus.auth.application.controller;

import com.twinfang.sejongcampus.auth.application.dto.request.LoginRequest;
import com.twinfang.sejongcampus.auth.application.dto.response.TokenResponse;
import com.twinfang.sejongcampus.auth.application.service.AuthService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequiredArgsConstructor
public class AuthController {

  private final AuthService authService;

  @PostMapping("/api/auth/login")
  public TokenResponse login(@Valid @RequestBody LoginRequest request) {
    return new TokenResponse(authService.login(request.studentId(), request.password()));
  }
}
