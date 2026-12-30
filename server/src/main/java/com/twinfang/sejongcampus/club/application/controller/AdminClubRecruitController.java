package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.club.application.dto.request.ClubPostRequest;
import com.twinfang.sejongcampus.club.application.dto.request.InterviewTimeRequest;
import com.twinfang.sejongcampus.club.application.dto.request.RecruitDecisionRequest;
import com.twinfang.sejongcampus.club.application.dto.request.RecruitInterviewRequest;
import com.twinfang.sejongcampus.club.application.dto.request.RecruitMemoRequest;
import com.twinfang.sejongcampus.club.application.dto.request.RecruitResultRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitApplicationResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitApplicationsResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitResultSentResponse;
import com.twinfang.sejongcampus.club.application.service.AdminClubRecruitService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 관리자가 다루는 동아리의 글과 지원서 */
@RestController
@RequestMapping("/api/admin/clubs/{clubId}")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.CLUB_RUN)
public class AdminClubRecruitController {

  private final AdminClubRecruitService recruitService;
  private final AdminAuthService adminAuthService;
  private final CsvDownload csvDownload;

  @PostMapping("/posts")
  @ResponseStatus(HttpStatus.CREATED)
  public ClubResponse createPost(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @Valid @RequestBody ClubPostRequest request) {
    return recruitService.createPost(clubId, request, adminName(jwt));
  }

  @PutMapping("/posts/{postId}")
  public ClubResponse updatePost(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @Valid @RequestBody ClubPostRequest request) {
    return recruitService.updatePost(clubId, postId, request, adminName(jwt));
  }

  @DeleteMapping("/posts/{postId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deletePost(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    recruitService.deletePost(clubId, postId, adminName(jwt));
  }

  @GetMapping("/recruits/{postId}/applications")
  public RecruitApplicationsResponse getApplications(@PathVariable UUID clubId, @PathVariable UUID postId) {
    return recruitService.getApplications(clubId, postId);
  }

  @GetMapping("/recruits/{postId}/applications/download")
  public ResponseEntity<String> download(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    return csvDownload.respond(recruitService.download(clubId, postId, adminName(jwt)));
  }

  @GetMapping("/recruits/{postId}/applications/{id}")
  public RecruitApplicationResponse getApplication(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @PathVariable UUID id) {
    return recruitService.getApplication(clubId, postId, id, adminName(jwt));
  }

  /** 결과를 보내기 전에는 지원자에게 보이지 않는다 */
  @PutMapping("/recruits/{postId}/applications/{id}/decision")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void decide(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @PathVariable UUID id, @RequestBody RecruitDecisionRequest request) {
    recruitService.decide(clubId, postId, id, request.decision(), adminName(jwt));
  }

  @PutMapping("/recruits/{postId}/applications/{id}/memo")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeMemo(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @PathVariable UUID id, @Valid @RequestBody RecruitMemoRequest request) {
    recruitService.changeMemo(clubId, postId, id, request.memo(), adminName(jwt));
  }

  /** 정했지만 아직 알리지 않은 지원자에게 결과를 보낸다 */
  @PostMapping("/recruits/{postId}/applications/send")
  public RecruitResultSentResponse sendResults(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @Valid @RequestBody(required = false) RecruitResultRequest request) {
    return recruitService.sendResults(clubId, postId, RecruitResultRequest.messageOf(request), adminName(jwt));
  }

  /** 면접 시간을 열거나 고친다 */
  @PutMapping("/recruits/{postId}/interview")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void openInterview(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId,
      @Valid @RequestBody RecruitInterviewRequest request) {
    recruitService.openInterview(clubId, postId, request, adminName(jwt));
  }

  @PostMapping("/recruits/{postId}/interview/remind")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void remindInterview(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    recruitService.remindInterview(clubId, postId, adminName(jwt));
  }

  /** 되는 시간에 맞춰 시간표를 짠다. 확정하기 전에는 지원자에게 보이지 않는다 */
  @PostMapping("/recruits/{postId}/interview/plan")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void planInterview(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    recruitService.planInterview(clubId, postId, adminName(jwt));
  }

  @PostMapping("/recruits/{postId}/interview/confirm")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void confirmInterview(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId) {
    recruitService.confirmInterview(clubId, postId, adminName(jwt));
  }

  @PutMapping("/recruits/{postId}/applications/{id}/interview")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void moveInterview(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId, @PathVariable UUID id,
      @RequestBody InterviewTimeRequest request) {
    recruitService.moveInterview(clubId, postId, id, request.at(), adminName(jwt));
  }

  @PostMapping("/recruits/{postId}/applications/{id}/interview/keep")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void keepInterview(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID postId, @PathVariable UUID id) {
    recruitService.keepInterview(clubId, postId, id, adminName(jwt));
  }

  private String adminName(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
