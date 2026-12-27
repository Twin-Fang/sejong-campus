package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.util.Collection;
import java.util.UUID;

/** NotificationRequested와 같지만 같은 내용을 여러 학생에게 한 번에 보낸다. 받을 학생이 없어도 된다 */
public record GroupNotificationRequested(Collection<UUID> memberIds, NotificationKind kind, String key, String title, String body, String path) {
}
