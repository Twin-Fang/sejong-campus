package com.twinfang.sejongcampus.evaluation.application.controller;

import com.twinfang.sejongcampus.evaluation.application.dto.request.OpinionRequest;
import com.twinfang.sejongcampus.evaluation.application.dto.request.SurveyRequest;
import com.twinfang.sejongcampus.evaluation.application.dto.response.EvaluationDraftResponse;
import com.twinfang.sejongcampus.evaluation.application.dto.response.EvaluationFormResponse;
import com.twinfang.sejongcampus.evaluation.application.service.EvaluationService;
import com.twinfang.sejongcampus.evaluation.core.EvaluationTerm;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me/evaluations")
@RequiredArgsConstructor
public class EvaluationController {

  private final EvaluationService evaluationService;

  @GetMapping
  public EvaluationTerm getEvaluations(@AuthenticationPrincipal Jwt jwt) {
    return evaluationService.getEvaluations(memberId(jwt));
  }

  @GetMapping("/{courseNumber}/{section}")
  public EvaluationFormResponse getForm(@AuthenticationPrincipal Jwt jwt, @PathVariable String courseNumber, @PathVariable String section) {
    return evaluationService.getForm(memberId(jwt), courseNumber, section);
  }

  // 초안만 만들고 학교에는 보내지 않는다
  @PostMapping("/{courseNumber}/{section}/draft")
  public EvaluationDraftResponse draft(@AuthenticationPrincipal Jwt jwt, @PathVariable String courseNumber, @PathVariable String section) {
    return evaluationService.draft(memberId(jwt), courseNumber, section);
  }

  @PostMapping("/{courseNumber}/{section}/survey")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void submitSurvey(@AuthenticationPrincipal Jwt jwt, @PathVariable String courseNumber, @PathVariable String section,
      @Valid @RequestBody SurveyRequest request) {
    evaluationService.submitSurvey(memberId(jwt), courseNumber, section, request);
  }

  @PostMapping("/{courseNumber}/{section}/opinion")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void submitOpinion(@AuthenticationPrincipal Jwt jwt, @PathVariable String courseNumber, @PathVariable String section,
      @Valid @RequestBody OpinionRequest request) {
    evaluationService.submitOpinion(memberId(jwt), courseNumber, section, request.toOpinion());
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
