package com.twinfang.sejongcampus.member.application.controller;

import com.twinfang.sejongcampus.member.application.dto.request.UpdateInterestsRequest;
import com.twinfang.sejongcampus.member.application.dto.response.MemberResponse;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/members/me")
@RequiredArgsConstructor
public class MemberController {

  private final MemberService memberService;

  @GetMapping
  public MemberResponse getMe(@AuthenticationPrincipal Jwt jwt) {
    return MemberResponse.from(memberService.getMember(UUID.fromString(jwt.getSubject())));
  }

  @PatchMapping("/interests")
  public MemberResponse updateInterests(@AuthenticationPrincipal Jwt jwt,
      @Valid @RequestBody UpdateInterestsRequest request) {
    return MemberResponse.from(
        memberService.updateInterests(UUID.fromString(jwt.getSubject()), request.interests()));
  }
}
