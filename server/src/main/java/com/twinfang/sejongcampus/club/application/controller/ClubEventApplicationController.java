package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.ClubEventApplicationRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubEventReceiptRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubPaymentRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventApplicationsResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.PastEventFormResponse;
import com.twinfang.sejongcampus.club.application.service.ClubEventApplicationService;
import com.twinfang.sejongcampus.club.application.service.ClubEventReviewService;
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

/** 행사의 참석 신청서. application은 부원이 내는 자기 신청이고 applications는 여는 동아리의 운영진이 본다 */
@RestController
@RequestMapping("/api/me/clubs/{clubId}/events")
@RequiredArgsConstructor
public class ClubEventApplicationController {

  private final ClubEventApplicationService applicationService;
  private final ClubEventReviewService reviewService;
  private final CsvDownload csvDownload;
  private final FileDownload fileDownload;

  @PostMapping("/{eventId}/application")
  @ResponseStatus(HttpStatus.CREATED)
  public void apply(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId,
      @Valid @RequestBody ClubEventApplicationRequest request) {
    applicationService.apply(clubId, eventId, memberId(jwt), request);
  }

  @PutMapping("/{eventId}/application")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void edit(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId,
      @Valid @RequestBody ClubEventApplicationRequest request) {
    applicationService.edit(clubId, eventId, memberId(jwt), request);
  }

  @DeleteMapping("/{eventId}/application")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancelMine(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId) {
    applicationService.cancel(clubId, eventId, memberId(jwt));
  }

  /** 송금 캡처만 올리거나 바꾼다. 답하는 기한이 지나도 된다 */
  @PutMapping("/{eventId}/application/receipt")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeReceipt(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId,
      @Valid @RequestBody ClubEventReceiptRequest request) {
    applicationService.changeReceipt(clubId, eventId, memberId(jwt), request.receiptId());
  }

  /** 다시 쓸 수 있는 지난 신청서 */
  @GetMapping("/forms")
  public List<PastEventFormResponse> getPastForms(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return reviewService.getPastForms(clubId, memberId(jwt));
  }

  @GetMapping("/{eventId}/applications")
  public ClubEventApplicationsResponse getApplications(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId) {
    return reviewService.getApplications(clubId, eventId, memberId(jwt));
  }

  @GetMapping("/{eventId}/applications/download")
  public ResponseEntity<String> download(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId) {
    return csvDownload.respond(reviewService.download(clubId, eventId, memberId(jwt)));
  }

  @GetMapping("/{eventId}/applications/{id}/files/{fileId}")
  public ResponseEntity<Resource> getFile(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId,
      @PathVariable UUID id, @PathVariable UUID fileId) {
    return fileDownload.respond(reviewService.getFile(clubId, eventId, id, fileId, memberId(jwt)), CacheControl.noStore());
  }

  @PutMapping("/{eventId}/applications/{id}/payment")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changePayment(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId,
      @PathVariable UUID id, @Valid @RequestBody ClubPaymentRequest request) {
    reviewService.changePayment(clubId, eventId, id, memberId(jwt), request);
  }

  @DeleteMapping("/{eventId}/applications/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancel(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId, @PathVariable UUID id) {
    reviewService.cancel(clubId, eventId, id, memberId(jwt));
  }

  /** 참가비를 내지 않은 사람에게 하루 한 번 다시 알린다 */
  @PostMapping("/{eventId}/applications/remind")
  public ClubRemindedResponse remindFee(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID eventId) {
    return reviewService.remindFee(clubId, eventId, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
