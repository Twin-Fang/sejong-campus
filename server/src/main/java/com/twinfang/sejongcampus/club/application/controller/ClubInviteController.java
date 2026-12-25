package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.ClubJoinRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubInvitationResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubInviteResponse;
import com.twinfang.sejongcampus.club.application.service.ClubInviteService;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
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

  @GetMapping("/invitation")
  public ClubInvitationResponse getInvitation(@AuthenticationPrincipal Jwt jwt, @RequestParam String code) {
    return clubInviteService.getInvitation(memberId(jwt), code);
  }

  /** 들어간 동아리의 id를 준다 */
  @PostMapping("/invitation")
  public CreatedResponse join(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ClubJoinRequest request) {
    return new CreatedResponse(clubInviteService.join(memberId(jwt), request.code()));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
