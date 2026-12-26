package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.response.ClubGuideResponse;
import com.twinfang.sejongcampus.club.application.service.ClubGuideService;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** 동아리의 회장단만 보는 세종캠퍼스 안내 */
@RestController
@RequestMapping("/api/me/clubs/{clubId}/guides")
@RequiredArgsConstructor
public class ClubGuideController {

  private final ClubGuideService guideService;

  @GetMapping
  public PagedModel<ClubGuideResponse> getGuides(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(guideService.getGuides(clubId, UUID.fromString(jwt.getSubject()), page, size));
  }

  /** 열면 읽은 것으로 남긴다 */
  @GetMapping("/{id}")
  public ClubGuideResponse getGuide(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    return guideService.getGuide(clubId, id, UUID.fromString(jwt.getSubject()));
  }
}
