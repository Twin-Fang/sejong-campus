package com.twinfang.sejongcampus.member.application.controller;

import com.twinfang.sejongcampus.member.application.dto.response.PublicProfileResponse;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/members")
@RequiredArgsConstructor
public class MemberProfileController {

  private final MemberService memberService;

  @GetMapping("/{memberId}/profile")
  public PublicProfileResponse getPublicProfile(@PathVariable UUID memberId) {
    return PublicProfileResponse.from(memberService.getPublishedMember(memberId));
  }
}
