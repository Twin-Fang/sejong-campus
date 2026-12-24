package com.twinfang.sejongcampus.notification.application.controller;

import com.twinfang.sejongcampus.notification.application.dto.request.DeviceRequest;
import com.twinfang.sejongcampus.notification.application.dto.request.NotificationSettingRequest;
import com.twinfang.sejongcampus.notification.application.dto.response.NotificationSettingResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.PushTestResponse;
import com.twinfang.sejongcampus.notification.application.service.NotificationSender;
import com.twinfang.sejongcampus.notification.application.service.NotificationSettingService;
import com.twinfang.sejongcampus.notification.application.service.PushService;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me/notifications")
@RequiredArgsConstructor
public class NotificationSettingController {

  private final NotificationSettingService notificationSettingService;
  private final PushService pushService;
  private final NotificationSender notificationSender;

  @GetMapping("/settings")
  public NotificationSettingResponse getSettings(@AuthenticationPrincipal Jwt jwt) {
    return notificationSettingService.get(memberId(jwt));
  }

  @PatchMapping("/settings")
  public NotificationSettingResponse updateSettings(@AuthenticationPrincipal Jwt jwt,
      @Valid @RequestBody NotificationSettingRequest request) {
    return notificationSettingService.update(memberId(jwt), request);
  }

  // 앱을 켤 때와 토큰이 바뀔 때마다 부른다. 지우는 것은 로그아웃이 한다
  @PutMapping("/device")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void registerDevice(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody DeviceRequest request) {
    pushService.registerDevice(memberId(jwt), request.token(), request.platform());
  }

  @PostMapping("/test")
  public PushTestResponse sendTest(@AuthenticationPrincipal Jwt jwt) {
    return new PushTestResponse(notificationSender.send(memberId(jwt), NotificationMessage.of(NotificationDomain.SERVICE,
        "TEST:" + UUID.randomUUID(), "알림이 잘 도착했어요", "이제 놓치기 쉬운 소식을 알려 드릴게요.", null)));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
