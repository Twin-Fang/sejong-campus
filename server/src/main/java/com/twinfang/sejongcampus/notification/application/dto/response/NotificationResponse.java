package com.twinfang.sejongcampus.notification.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/**
 * noticeCount가 1보다 크면 묶음 알림이라, 눌렀을 때 그 안의 공지 목록을 보여 준다. path가 있으면 그 화면을 연다.
 * domain은 배포하는 동안 이전 서버가 새 도메인을 만나도 읽을 수 있게 글자로 둔다
 */
public record NotificationResponse(UUID id, String domain, String title, String body, String path, boolean read,
    Instant createdAt, int noticeCount) {
}
