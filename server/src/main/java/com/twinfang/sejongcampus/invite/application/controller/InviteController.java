package com.twinfang.sejongcampus.invite.application.controller;

import com.twinfang.sejongcampus.invite.application.dto.request.InviteCodeRequest;
import com.twinfang.sejongcampus.invite.application.dto.response.InviteCheckResponse;
import com.twinfang.sejongcampus.invite.application.dto.response.InviteResponse;
import com.twinfang.sejongcampus.invite.application.service.InviteService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequiredArgsConstructor
public class InviteController {

  private final InviteService inviteService;

  @GetMapping("/api/me/invite")
  public InviteResponse getInvite(@AuthenticationPrincipal Jwt jwt) {
    return inviteService.getInvite(UUID.fromString(jwt.getSubject()));
  }

  /** 가입하기 전에 코드가 맞는지 본다. 누구의 코드인지는 알리지 않는다 */
  @PostMapping("/api/auth/invite-code")
  public InviteCheckResponse check(@Valid @RequestBody InviteCodeRequest request) {
    return inviteService.check(request.code());
  }
}
