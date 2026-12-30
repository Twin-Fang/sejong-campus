package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.RecruitDecisionRequest;
import com.twinfang.sejongcampus.club.application.dto.request.RecruitMemoRequest;
import com.twinfang.sejongcampus.club.application.dto.request.RecruitResultRequest;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitApplicationResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitApplicationsResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitResultSentResponse;
import com.twinfang.sejongcampus.club.application.service.ClubRecruitReviewService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 운영진이 보는 지원서 */
@RestController
@RequestMapping("/api/me/clubs/{clubId}/recruits/{postId}/applications")
@RequiredArgsConstructor
public class ClubRecruitReviewController {

  private final ClubRecruitReviewService reviewService;
  private final CsvDownload csvDownload;

  @GetMapping
  public RecruitApplicationsResponse getApplications(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    return reviewService.getApplications(clubId, postId, memberId(jwt));
  }

  @GetMapping("/download")
  public ResponseEntity<String> download(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    return csvDownload.respond(reviewService.download(clubId, postId, memberId(jwt)));
  }

  @GetMapping("/{id}")
  public RecruitApplicationResponse getApplication(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @PathVariable UUID id) {
    return reviewService.getApplication(clubId, postId, id, memberId(jwt));
  }

  /** 결과를 보내기 전에는 지원자에게 보이지 않는다 */
  @PutMapping("/{id}/decision")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void decide(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @PathVariable UUID id, @RequestBody RecruitDecisionRequest request) {
    reviewService.decide(clubId, postId, id, memberId(jwt), request.decision());
  }

  @PutMapping("/{id}/memo")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeMemo(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @PathVariable UUID id, @Valid @RequestBody RecruitMemoRequest request) {
    reviewService.changeMemo(clubId, postId, id, memberId(jwt), request.memo());
  }

  /** 정했지만 아직 알리지 않은 지원자에게 결과를 보낸다 */
  @PostMapping("/send")
  public RecruitResultSentResponse sendResults(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @Valid @RequestBody(required = false) RecruitResultRequest request) {
    return reviewService.sendResults(clubId, postId, memberId(jwt), RecruitResultRequest.messageOf(request));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
