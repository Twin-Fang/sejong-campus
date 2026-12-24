package com.twinfang.sejongcampus.timetable.application.controller;

import com.twinfang.sejongcampus.timetable.application.dto.request.WizardConditionRequest;
import com.twinfang.sejongcampus.timetable.application.dto.request.WizardRequest;
import com.twinfang.sejongcampus.timetable.application.dto.response.WizardConditionResponse;
import com.twinfang.sejongcampus.timetable.application.dto.response.WizardPlansResponse;
import com.twinfang.sejongcampus.timetable.application.dto.response.WizardResponse;
import com.twinfang.sejongcampus.timetable.application.service.TimetableWizardService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me/timetables/wizard")
@RequiredArgsConstructor
public class TimetableWizardController {

  private final TimetableWizardService wizardService;

  @GetMapping
  public WizardResponse start(@AuthenticationPrincipal Jwt jwt, @RequestParam int year, @RequestParam String termCode) {
    return wizardService.start(toMemberId(jwt), year, termCode);
  }

  @PostMapping("/condition")
  public WizardConditionResponse readCondition(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody WizardConditionRequest request) {
    return wizardService.readCondition(toMemberId(jwt), request);
  }

  @PostMapping
  public WizardPlansResponse plan(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody WizardRequest request) {
    return wizardService.plan(toMemberId(jwt), request);
  }

  private UUID toMemberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
