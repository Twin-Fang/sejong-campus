package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.util.UUID;

/** 다른 기능이 알림을 부탁할 때 내는 이벤트. 그 일이 저장된 뒤에 보내고, 학생이 이 종류를 껐으면 보내지 않는다 */
public record NotificationRequested(UUID memberId, NotificationKind kind, String key, String title, String body, String path) {
}
