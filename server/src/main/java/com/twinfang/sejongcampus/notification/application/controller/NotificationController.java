package com.twinfang.sejongcampus.notification.application.controller;

import com.twinfang.sejongcampus.notification.application.dto.response.NotificationDetailResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.NotificationResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.UnreadNotificationResponse;
import com.twinfang.sejongcampus.notification.application.service.NotificationService;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

// 알림함. 내 활동에 보이는 커뮤니티 알림은 /api/community/notifications에 따로 있다
@RestController
@RequestMapping("/api/me/notifications")
@RequiredArgsConstructor
public class NotificationController {

  private final NotificationService notificationService;

  @GetMapping
  public PagedModel<NotificationResponse> getNotifications(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(notificationService.getNotifications(memberId(jwt), page, size));
  }

  @GetMapping("/unread-count")
  public UnreadNotificationResponse countUnread(@AuthenticationPrincipal Jwt jwt) {
    return new UnreadNotificationResponse(notificationService.countUnread(memberId(jwt)));
  }

  @GetMapping("/{id}")
  public NotificationDetailResponse getNotification(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return notificationService.getNotification(memberId(jwt), id);
  }

  @PutMapping("/{id}/read")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void read(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    notificationService.read(memberId(jwt), id);
  }

  @PutMapping("/read")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void readAll(@AuthenticationPrincipal Jwt jwt) {
    notificationService.readAll(memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
