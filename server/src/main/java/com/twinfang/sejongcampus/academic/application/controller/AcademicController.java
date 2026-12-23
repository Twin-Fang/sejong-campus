package com.twinfang.sejongcampus.academic.application.controller;

import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse;
import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me/academic")
@RequiredArgsConstructor
public class AcademicController {

  private final AcademicService academicService;

  @GetMapping
  public AcademicResponse getAcademic(@AuthenticationPrincipal Jwt jwt) {
    return academicService.getAcademic(UUID.fromString(jwt.getSubject()));
  }

  @PutMapping("/consent")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void consent(@AuthenticationPrincipal Jwt jwt) {
    academicService.consent(UUID.fromString(jwt.getSubject()));
  }

  @DeleteMapping("/consent")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void withdrawConsent(@AuthenticationPrincipal Jwt jwt) {
    academicService.withdrawConsent(UUID.fromString(jwt.getSubject()));
  }
}
