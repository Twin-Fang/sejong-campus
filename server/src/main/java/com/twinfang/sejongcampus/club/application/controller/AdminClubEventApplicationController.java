package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.club.application.dto.request.ClubPaymentRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventApplicationsResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.PastEventFormResponse;
import com.twinfang.sejongcampus.club.application.service.AdminClubEventReviewService;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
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

/** 관리자가 다루는 행사의 참석 신청서와 참가비 */
@RestController
@RequestMapping("/api/admin/clubs/{clubId}/events")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.CLUB_RUN)
public class AdminClubEventApplicationController {

  private final AdminClubEventReviewService reviewService;
  private final AdminAuthService adminAuthService;
  private final CsvDownload csvDownload;
  private final FileDownload fileDownload;

  /** 다시 쓸 수 있는 지난 신청서 */
  @GetMapping("/forms")
  public List<PastEventFormResponse> getPastForms(@PathVariable UUID clubId) {
    return reviewService.getPastForms(clubId);
  }

  @GetMapping("/{eventId}/applications")
  public ClubEventApplicationsResponse getApplications(@PathVariable UUID clubId, @PathVariable UUID eventId) {
    return reviewService.getApplications(clubId, eventId);
  }

  @GetMapping("/{eventId}/applications/download")
  public ResponseEntity<String> download(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId) {
    return csvDownload.respond(reviewService.download(clubId, eventId, adminName(jwt)));
  }

  @GetMapping("/{eventId}/applications/{id}/files/{fileId}")
  public ResponseEntity<Resource> getFile(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId,
      @PathVariable UUID id, @PathVariable UUID fileId) {
    return fileDownload.respond(reviewService.getFile(clubId, eventId, id, fileId, adminName(jwt)), CacheControl.noStore());
  }

  @PutMapping("/{eventId}/applications/{id}/payment")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changePayment(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId,
      @PathVariable UUID id, @Valid @RequestBody ClubPaymentRequest request) {
    reviewService.changePayment(clubId, eventId, id, request, adminName(jwt));
  }

  @DeleteMapping("/{eventId}/applications/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancel(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId, @PathVariable UUID id) {
    reviewService.cancel(clubId, eventId, id, adminName(jwt));
  }

  /** 참가비를 내지 않은 사람에게 하루 한 번 다시 알린다 */
  @PostMapping("/{eventId}/applications/remind")
  public ClubRemindedResponse remindFee(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId) {
    return reviewService.remindFee(clubId, eventId, adminName(jwt));
  }

  private String adminName(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
