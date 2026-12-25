package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.response.ClubHomeResponse;
import com.twinfang.sejongcampus.club.application.service.ClubHomeService;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** 내 동아리의 새 소식과 할 일 */
@RestController
@RequestMapping("/api/me/clubs")
@RequiredArgsConstructor
public class ClubHomeController {

  private final ClubHomeService clubHomeService;

  @GetMapping("/home")
  public List<ClubHomeResponse> getHomes(@AuthenticationPrincipal Jwt jwt) {
    return clubHomeService.getHomes(memberId(jwt));
  }

  @GetMapping("/{clubId}/home")
  public ClubHomeResponse getHome(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return clubHomeService.getHome(clubId, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
