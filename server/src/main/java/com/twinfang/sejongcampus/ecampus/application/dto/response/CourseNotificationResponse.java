package com.twinfang.sejongcampus.ecampus.application.dto.response;

import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.util.List;

public record CourseNotificationResponse(List<NotificationKind> mutedKinds) {
}
