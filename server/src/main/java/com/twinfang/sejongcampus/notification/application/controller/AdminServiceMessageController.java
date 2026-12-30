package com.twinfang.sejongcampus.notification.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.notification.application.dto.request.ServiceMessageRequest;
import com.twinfang.sejongcampus.notification.application.dto.response.ServiceMessageResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.ServiceMessagesResponse;
import com.twinfang.sejongcampus.notification.application.service.ServiceMessageService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/service-messages")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.SERVICE_MESSAGE)
public class AdminServiceMessageController {

  private final ServiceMessageService serviceMessageService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public ServiceMessagesResponse getMessages() {
    return serviceMessageService.getMessages();
  }

  @PostMapping
  public ServiceMessageResponse send(@Valid @RequestBody ServiceMessageRequest request, @AuthenticationPrincipal Jwt jwt) {
    return serviceMessageService.send(request, adminAuthService.displayName(jwt.getSubject()));
  }
}
