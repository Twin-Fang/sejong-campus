package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.dto.request.ClubMembersRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubMemberAddedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubMembersResponse;
import com.twinfang.sejongcampus.club.application.service.ClubMembershipService;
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
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me/clubs/{clubId}/members")
@RequiredArgsConstructor
public class ClubMemberController {

  private final ClubMembershipService membershipService;

  @GetMapping
  public ClubMembersResponse getMembers(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    return membershipService.getMembers(clubId, memberId(jwt));
  }

  @PostMapping
  public ClubMemberAddedResponse add(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @Valid @RequestBody ClubMembersRequest request) {
    return membershipService.add(clubId, request.studentIds(), memberId(jwt));
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void remove(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId, @PathVariable UUID id) {
    membershipService.remove(clubId, id, memberId(jwt));
  }

  /** 스스로 빠진다 */
  @DeleteMapping("/me")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void leave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID clubId) {
    membershipService.remove(clubId, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
