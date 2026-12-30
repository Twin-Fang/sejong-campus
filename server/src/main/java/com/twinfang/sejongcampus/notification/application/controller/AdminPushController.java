package com.twinfang.sejongcampus.notification.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.notification.application.dto.request.PushTestRequest;
import com.twinfang.sejongcampus.notification.application.dto.response.DeviceDeliveryResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.MemberPushResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.SentNotificationResponse;
import com.twinfang.sejongcampus.notification.application.service.AdminPushService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/members/{memberId}")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.MEMBER_PUSH)
public class AdminPushController {

  private final AdminPushService adminPushService;
  private final AdminAuthService adminAuthService;

  @GetMapping("/push")
  public MemberPushResponse getMemberPush(@PathVariable UUID memberId) {
    return adminPushService.getMemberPush(memberId);
  }

  @PostMapping("/push/test")
  public List<DeviceDeliveryResponse> sendTest(@PathVariable UUID memberId, @Valid @RequestBody PushTestRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return adminPushService.sendTest(memberId, request, adminAuthService.displayName(jwt.getSubject()));
  }

  @GetMapping("/notifications")
  public PagedModel<SentNotificationResponse> getSent(@PathVariable UUID memberId,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminPushService.getSent(memberId, page, size));
  }
}
