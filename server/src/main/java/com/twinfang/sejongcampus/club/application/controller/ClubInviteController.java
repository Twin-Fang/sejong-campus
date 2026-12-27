package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.ClubInviteAcceptingRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubInviteResponse;
import com.twinfang.sejongcampus.club.application.service.ClubInviteService;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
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

/** 동아리 초대 링크 */
@RestController
@RequestMapping("/api/me/clubs")
@RequiredArgsConstructor
public class ClubInviteController {

  private final ClubInviteService clubInviteService;

  @GetMapping("/{clubId}/invite")
  public ClubInviteResponse get(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return clubInviteService.get(clubId, memberId(jwt));
  }

  /** 새로 만들면 옛 링크는 쓸 수 없다 */
  @PostMapping("/{clubId}/invite")
  public ClubInviteResponse create(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return clubInviteService.create(clubId, memberId(jwt));
  }

  @DeleteMapping("/{clubId}/invite")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    clubInviteService.delete(clubId, memberId(jwt));
  }

  /** 끄면 새 신청만 막는다. 링크 주소와 이미 들어온 신청은 그대로다 */
  @PutMapping("/{clubId}/invite/accepting")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeAccepting(@PathVariable UUID clubId, @AuthenticationPrincipal Jwt jwt, @RequestBody ClubInviteAcceptingRequest request) {
    clubInviteService.changeAccepting(clubId, memberId(jwt), request.accepting());
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
