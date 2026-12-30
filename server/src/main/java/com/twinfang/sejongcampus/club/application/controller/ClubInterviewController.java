package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.InterviewTimeRequest;
import com.twinfang.sejongcampus.club.application.dto.request.RecruitInterviewRequest;
import com.twinfang.sejongcampus.club.application.service.ClubInterviewService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 운영진이 정하는 면접 시간 */
@RestController
@RequestMapping("/api/me/clubs/{clubId}/recruits/{postId}")
@RequiredArgsConstructor
public class ClubInterviewController {

  private final ClubInterviewService interviewService;

  /** 면접 시간을 열거나 고친다 */
  @PutMapping("/interview")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void open(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @Valid @RequestBody RecruitInterviewRequest request) {
    interviewService.open(clubId, postId, memberId(jwt), request);
  }

  @PostMapping("/interview/remind")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void remind(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    interviewService.remind(clubId, postId, memberId(jwt));
  }

  /** 되는 시간에 맞춰 시간표를 짠다. 확정하기 전에는 지원자에게 보이지 않는다 */
  @PostMapping("/interview/plan")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void plan(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    interviewService.plan(clubId, postId, memberId(jwt));
  }

  @PostMapping("/interview/confirm")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void confirm(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    interviewService.confirm(clubId, postId, memberId(jwt));
  }

  @PutMapping("/applications/{id}/interview")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void move(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId, @PathVariable UUID id,
      @RequestBody InterviewTimeRequest request) {
    interviewService.move(clubId, postId, id, memberId(jwt), request.at());
  }

  @PostMapping("/applications/{id}/interview/keep")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void keep(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId, @PathVariable UUID id) {
    interviewService.keep(clubId, postId, id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
