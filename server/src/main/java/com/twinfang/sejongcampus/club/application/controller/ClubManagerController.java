package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.ClubManagerRequest;
import com.twinfang.sejongcampus.club.application.service.ClubManagerService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 운영진을 정하고 빼는 일. id는 회원이 아니라 부원이나 운영진 명단의 줄이다 */
@RestController
@RequestMapping("/api/me/clubs/{clubId}/managers")
@RequiredArgsConstructor
public class ClubManagerController {

  private final ClubManagerService clubManagerService;

  /** grade가 PRESIDENT면 회장을 넘긴다 */
  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void change(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id,
      @Valid @RequestBody ClubManagerRequest request) {
    clubManagerService.change(clubId, id, memberId(jwt), request);
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void remove(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    clubManagerService.remove(clubId, id, memberId(jwt));
  }

  @DeleteMapping("/me")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void resign(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    clubManagerService.resign(clubId, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
