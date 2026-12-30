package com.twinfang.sejongcampus.invite.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.invite.application.dto.request.InviteTakeBackRequest;
import com.twinfang.sejongcampus.invite.application.dto.response.AdminInviteResponse;
import com.twinfang.sejongcampus.invite.application.service.InviteService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/invites")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.INVITE)
public class AdminInviteController {

  private final InviteService inviteService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public PagedModel<AdminInviteResponse> search(@RequestParam(defaultValue = "") String query,
      @RequestParam(defaultValue = "0") @Min(0) int page) {
    return inviteService.search(query.strip(), page);
  }

  @PostMapping("/{id}/take-back")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void takeBack(@PathVariable UUID id, @Valid @RequestBody InviteTakeBackRequest request, @AuthenticationPrincipal Jwt jwt) {
    inviteService.takeBack(id, request.reason().strip(), adminAuthService.displayName(jwt.getSubject()));
  }
}
