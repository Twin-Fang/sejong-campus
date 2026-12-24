package com.twinfang.sejongcampus.mission.application.controller;

import com.twinfang.sejongcampus.mission.application.dto.MissionBoardResponse;
import com.twinfang.sejongcampus.mission.application.dto.MissionClaimRequest;
import com.twinfang.sejongcampus.mission.application.dto.MissionClaimResponse;
import com.twinfang.sejongcampus.mission.application.dto.MissionCodeRequest;
import com.twinfang.sejongcampus.mission.application.service.MissionService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me/missions")
@RequiredArgsConstructor
public class MissionController {

  private final MissionService missionService;

  @GetMapping
  public MissionBoardResponse getBoard(@AuthenticationPrincipal Jwt jwt) {
    return missionService.getBoard(memberId(jwt));
  }

  @PostMapping("/claims")
  public MissionClaimResponse claim(@AuthenticationPrincipal Jwt jwt, @RequestBody MissionClaimRequest request) {
    return missionService.claim(memberId(jwt), request.id());
  }

  @PostMapping("/events/{id}/open")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void openLink(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    missionService.openLink(memberId(jwt), id);
  }

  @PostMapping("/events/{id}/code")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void enterCode(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody MissionCodeRequest request) {
    missionService.enterCode(memberId(jwt), id, request.code());
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
