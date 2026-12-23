package com.twinfang.sejongcampus.notification.application.dto.response;

import com.twinfang.sejongcampus.notification.core.NotificationType;
import java.time.Instant;
import java.util.UUID;

// noticeCount가 1보다 크면 묶음 알림이라, 눌렀을 때 그 안의 공지 목록을 보여 준다
public record NotificationResponse(UUID id, NotificationType type, String title, String body, boolean read,
    Instant createdAt, int noticeCount) {
}
