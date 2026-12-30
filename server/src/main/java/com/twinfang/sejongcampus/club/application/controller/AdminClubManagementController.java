package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.club.application.dto.request.ClubInviteAcceptingRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubJoinApproveRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubJoinRejectRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubManagerRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubRosterEditRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubRosterPhoneRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubInviteResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubJoinHandledResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubJoinRequestsResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRosterAskedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRosterResponse;
import com.twinfang.sejongcampus.club.application.service.AdminClubManagementService;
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

/** 관리자가 하는 운영진의 일. memberId는 회원이고 id는 명부의 줄이다 */
@RestController
@RequestMapping("/api/admin/clubs/{clubId}")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.CLUB_RUN)
public class AdminClubManagementController {

  private final AdminClubManagementService managementService;
  private final AdminAuthService adminAuthService;
  private final CsvDownload csvDownload;

  @PutMapping("/managers/{memberId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeManager(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID memberId,
      @Valid @RequestBody ClubManagerRequest request) {
    managementService.changeManager(clubId, memberId, request, adminName(jwt));
  }

  @GetMapping("/invite")
  public ClubInviteResponse getInvite(@PathVariable UUID clubId) {
    return managementService.getInvite(clubId);
  }

  @PostMapping("/invite")
  public ClubInviteResponse createInvite(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt) {
    return managementService.createInvite(clubId, adminName(jwt));
  }

  @DeleteMapping("/invite")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deleteInvite(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt) {
    managementService.deleteInvite(clubId, adminName(jwt));
  }

  /** 끄면 새 신청만 막는다. 링크 주소와 이미 들어온 신청은 그대로다 */
  @PutMapping("/invite/accepting")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeAccepting(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @RequestBody ClubInviteAcceptingRequest request) {
    managementService.changeAccepting(clubId, request.accepting(), adminName(jwt));
  }

  @GetMapping("/join-requests")
  public ClubJoinRequestsResponse getJoinRequests(@PathVariable UUID clubId) {
    return managementService.getJoinRequests(clubId);
  }

  @PostMapping("/join-requests/approve")
  public ClubJoinHandledResponse approveJoin(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt,
      @Valid @RequestBody ClubJoinApproveRequest request) {
    return managementService.approveJoin(clubId, request.ids(), adminName(jwt));
  }

  @PostMapping("/join-requests/reject")
  public ClubJoinHandledResponse rejectJoin(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt,
      @Valid @RequestBody ClubJoinRejectRequest request) {
    return managementService.rejectJoin(clubId, request.ids(), request.reason(), adminName(jwt));
  }

  @GetMapping("/roster")
  public ClubRosterResponse getRoster(@PathVariable UUID clubId) {
    return managementService.getRoster(clubId);
  }

  @GetMapping("/roster/download")
  public ResponseEntity<String> downloadRoster(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt) {
    return csvDownload.respond(managementService.downloadRoster(clubId, adminName(jwt)));
  }

  @PostMapping("/roster/ask")
  public ClubRosterAskedResponse askRoster(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt) {
    return managementService.askRoster(clubId, adminName(jwt));
  }

  @PutMapping("/roster/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void editRoster(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
      @Valid @RequestBody ClubRosterEditRequest request) {
    managementService.editRoster(clubId, id, request, adminName(jwt));
  }

  @PutMapping("/roster/{id}/phone")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeRosterPhone(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
      @Valid @RequestBody ClubRosterPhoneRequest request) {
    managementService.changeRosterPhone(clubId, id, request.phone(), adminName(jwt));
  }

  @DeleteMapping("/roster/{id}/edit")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void resetRoster(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    managementService.resetRoster(clubId, id, adminName(jwt));
  }

  @DeleteMapping("/roster/{id}/correction")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void resolveCorrection(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    managementService.resolveCorrection(clubId, id, adminName(jwt));
  }

  private String adminName(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
