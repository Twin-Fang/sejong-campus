package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.ClubJoinApproveRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubJoinRejectRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubJoinRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubInvitationResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubJoinHandledResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubJoinRequestsResponse;
import com.twinfang.sejongcampus.club.application.service.ClubJoinService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 초대 링크로 하는 가입 신청과 승인. /invitation과 /join-request는 학생이, /join-requests는 운영진이 쓴다 */
@RestController
@RequestMapping("/api/me/clubs")
@RequiredArgsConstructor
public class ClubJoinController {

  private final ClubJoinService clubJoinService;

  @GetMapping("/invitation")
  public ClubInvitationResponse getInvitation(@AuthenticationPrincipal Jwt jwt, @RequestParam String code) {
    return clubJoinService.getInvitation(memberId(jwt), code);
  }

  /** 가입을 신청한다. 이미 부원이거나 기다리고 있으면 그대로다 */
  @PostMapping("/invitation")
  public ClubInvitationResponse request(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ClubJoinRequest request) {
    return clubJoinService.request(memberId(jwt), request.code());
  }

  /** 알림에서 여는 내 신청 */
  @GetMapping("/{clubId}/join-request")
  public ClubInvitationResponse getMine(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return clubJoinService.getMine(memberId(jwt), clubId);
  }

  /** 거절된 뒤 링크 없이 다시 신청한다 */
  @PostMapping("/{clubId}/join-request")
  public ClubInvitationResponse requestAgain(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return clubJoinService.requestAgain(memberId(jwt), clubId);
  }

  @DeleteMapping("/{clubId}/join-request")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancel(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    clubJoinService.cancel(memberId(jwt), clubId);
  }

  @GetMapping("/{clubId}/join-requests")
  public ClubJoinRequestsResponse getRequests(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return clubJoinService.getRequests(clubId, memberId(jwt));
  }

  @PostMapping("/{clubId}/join-requests/approve")
  public ClubJoinHandledResponse approve(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId,
      @Valid @RequestBody ClubJoinApproveRequest request) {
    return clubJoinService.approve(clubId, request.ids(), memberId(jwt));
  }

  /** reason이 비어 있으면 기본 글을 보낸다 */
  @PostMapping("/{clubId}/join-requests/reject")
  public ClubJoinHandledResponse reject(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId,
      @Valid @RequestBody ClubJoinRejectRequest request) {
    return clubJoinService.reject(clubId, request.ids(), request.reason(), memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
