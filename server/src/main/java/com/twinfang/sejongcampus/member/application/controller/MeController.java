package com.twinfang.sejongcampus.member.application.controller;

import com.twinfang.sejongcampus.auth.application.service.SessionCookie;
import com.twinfang.sejongcampus.member.application.dto.request.AddInterestRequest;
import com.twinfang.sejongcampus.member.application.dto.request.ProfileRequest;
import com.twinfang.sejongcampus.member.application.dto.response.MemberResponse;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me")
@RequiredArgsConstructor
public class MeController {

  private final MemberService memberService;
  private final SessionCookie sessionCookie;

  @GetMapping
  public MemberResponse getMe(@AuthenticationPrincipal Jwt jwt) {
    return MemberResponse.of(memberService.getMember(memberId(jwt)), jwt.getExpiresAt());
  }

  @PatchMapping("/profile")
  public MemberResponse updateProfile(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ProfileRequest request) {
    return MemberResponse.of(memberService.updateProfile(memberId(jwt), request), jwt.getExpiresAt());
  }

  @PostMapping("/interests")
  public MemberResponse addInterest(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody AddInterestRequest request) {
    return MemberResponse.of(memberService.addInterest(memberId(jwt), request.code()), jwt.getExpiresAt());
  }

  @DeleteMapping
  public ResponseEntity<Void> withdraw(@AuthenticationPrincipal Jwt jwt) {
    memberService.withdraw(memberId(jwt));
    return ResponseEntity.noContent().header(HttpHeaders.SET_COOKIE, sessionCookie.expire()).build();
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
