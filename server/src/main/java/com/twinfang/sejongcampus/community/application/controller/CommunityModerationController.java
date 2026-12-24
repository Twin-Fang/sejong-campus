package com.twinfang.sejongcampus.community.application.controller;

import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.application.dto.response.BlockResponse;
import com.twinfang.sejongcampus.community.application.service.CommunityModerationService;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import jakarta.validation.Valid;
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
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/community")
@RequiredArgsConstructor
public class CommunityModerationController {

  private final CommunityModerationService moderationService;

  @PutMapping("/posts/{id}/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void reportPost(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ReportRequest request) {
    moderationService.report(CommunityTarget.POST, id, memberId(jwt), request);
  }

  @PutMapping("/comments/{id}/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void reportComment(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ReportRequest request) {
    moderationService.report(CommunityTarget.COMMENT, id, memberId(jwt), request);
  }

  @PutMapping("/posts/{id}/block")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void blockPostAuthor(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    moderationService.block(CommunityTarget.POST, id, memberId(jwt));
  }

  @PutMapping("/comments/{id}/block")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void blockCommentAuthor(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    moderationService.block(CommunityTarget.COMMENT, id, memberId(jwt));
  }

  @GetMapping("/blocks")
  public List<BlockResponse> getBlocks(@AuthenticationPrincipal Jwt jwt) {
    return moderationService.getBlocks(memberId(jwt));
  }

  @DeleteMapping("/blocks/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unblock(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    moderationService.unblock(memberId(jwt), id);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
