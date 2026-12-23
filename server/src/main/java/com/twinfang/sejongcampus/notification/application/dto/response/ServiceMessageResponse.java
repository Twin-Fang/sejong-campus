package com.twinfang.sejongcampus.notification.application.dto.response;

import java.time.Instant;
import java.util.UUID;

// recipients는 알림함에 받은 학생 수, delivered는 푸시를 받은 기기 수다
public record ServiceMessageResponse(UUID id, String title, String body, String sentBy, int recipients, int delivered,
    Instant createdAt) {
}
