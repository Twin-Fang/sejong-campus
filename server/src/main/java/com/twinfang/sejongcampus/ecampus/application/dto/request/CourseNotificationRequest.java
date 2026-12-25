package com.twinfang.sejongcampus.ecampus.application.dto.request;

import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import java.util.Map;

/** 바꿀 것만 보낸다. true면 알림을 받는다 */
public record CourseNotificationRequest(@NotEmpty(message = "바꿀 알림을 골라 주세요.") Map<NotificationKind, @NotNull Boolean> kinds) {

  @AssertTrue(message = "내 과목 알림을 골라 주세요.")
  public boolean isCourseKinds() {
    return kinds == null || kinds.keySet().stream().allMatch(kind -> kind.getDomain() == NotificationDomain.COURSE);
  }
}
