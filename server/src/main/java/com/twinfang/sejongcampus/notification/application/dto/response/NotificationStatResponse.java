package com.twinfang.sejongcampus.notification.application.dto.response;

import java.time.LocalDate;

/** 하루 동안 한 도메인에서 보낸 알림. waiting은 다시 보낼 것이다 */
public record NotificationStatResponse(LocalDate day, String domain, int total, int sent, int noDevice, int failed, int waiting) {
}
