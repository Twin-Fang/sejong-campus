package com.twinfang.sejongcampus.notification.application.controller;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.notification.application.dto.response.NotificationStatResponse;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/notifications")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.SERVICE_MESSAGE)
public class AdminNotificationController {

  private static final int DAYS = 14;

  private final NotificationRepository notificationRepository;

  /** 최근 2주 동안 날짜와 도메인마다 보낸 결과 */
  @GetMapping("/stats")
  public List<NotificationStatResponse> getStats() {
    return notificationRepository.findStats(DAYS);
  }
}
