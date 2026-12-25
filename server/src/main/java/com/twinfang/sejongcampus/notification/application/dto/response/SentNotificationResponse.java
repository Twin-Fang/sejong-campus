package com.twinfang.sejongcampus.notification.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/** 한 회원에게 보낸 알림과 푸시 결과. delivered는 푸시를 받은 기기 수다 */
public record SentNotificationResponse(UUID id, String domain, String title, String body, String path, String pushStatus,
    int delivered, boolean read, boolean test, Instant createdAt) {
}
