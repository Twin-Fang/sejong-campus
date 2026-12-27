package com.twinfang.sejongcampus.chat.application.dto.response;

/** 모든 방의 안 읽은 메시지. 알림을 끈 방은 빼고 방마다 100까지만 센다 */
public record ChatUnreadCountResponse(int count) {
}
