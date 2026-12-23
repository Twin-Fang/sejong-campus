package com.twinfang.sejongcampus.eligibility.application.controller;

import com.twinfang.sejongcampus.eligibility.application.dto.response.EligibilityResponse;
import com.twinfang.sejongcampus.eligibility.application.service.EligibilityService;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequiredArgsConstructor
public class EligibilityController {

  private final EligibilityService eligibilityService;

  @GetMapping("/api/me/notices/{id}/eligibility")
  public EligibilityResponse getEligibility(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return eligibilityService.getEligibility(UUID.fromString(jwt.getSubject()), id);
  }
}
