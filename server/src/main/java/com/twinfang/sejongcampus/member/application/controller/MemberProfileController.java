package com.twinfang.sejongcampus.member.application.controller;

import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.member.application.dto.response.PublicProfileResponse;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.application.service.ProfileReportService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/members/{memberId}")
@RequiredArgsConstructor
public class MemberProfileController {

  private final MemberService memberService;
  private final ProfileReportService profileReportService;

  @GetMapping("/profile")
  public PublicProfileResponse getPublicProfile(@PathVariable UUID memberId) {
    return PublicProfileResponse.of(memberService.getPublishedMember(memberId));
  }

  @PutMapping("/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@PathVariable UUID memberId, @AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ReportRequest request) {
    profileReportService.report(memberId, UUID.fromString(jwt.getSubject()), request);
  }
}
