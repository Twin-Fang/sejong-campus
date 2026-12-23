package com.twinfang.sejongcampus.activity.application.controller;

import com.twinfang.sejongcampus.activity.application.dto.response.SavedNoticeResponse;
import com.twinfang.sejongcampus.activity.application.service.ActivityService;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me")
@RequiredArgsConstructor
public class ActivityController {

  private final ActivityService activityService;

  @GetMapping("/saves")
  public List<SavedNoticeResponse> getSaves(@AuthenticationPrincipal Jwt jwt) {
    return activityService.getSaves(memberId(jwt));
  }

  @PutMapping("/saves/{noticeId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void save(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID noticeId) {
    activityService.save(memberId(jwt), noticeId);
  }

  @DeleteMapping("/saves/{noticeId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unsave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID noticeId) {
    activityService.unsave(memberId(jwt), noticeId);
  }

  @PutMapping("/views/{noticeId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void recordView(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID noticeId) {
    activityService.recordView(memberId(jwt), noticeId);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
