package com.twinfang.sejongcampus.competency.application.controller;

import com.twinfang.sejongcampus.competency.application.dto.response.CompetencyResponse;
import com.twinfang.sejongcampus.competency.application.service.CompetencyService;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me/competency")
@RequiredArgsConstructor
public class CompetencyController {

  private final CompetencyService competencyService;

  @GetMapping
  public CompetencyResponse getCompetency(@AuthenticationPrincipal Jwt jwt) {
    return competencyService.getCompetency(UUID.fromString(jwt.getSubject()));
  }

  @PutMapping("/consent")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void consent(@AuthenticationPrincipal Jwt jwt) {
    competencyService.consent(UUID.fromString(jwt.getSubject()));
  }
}
