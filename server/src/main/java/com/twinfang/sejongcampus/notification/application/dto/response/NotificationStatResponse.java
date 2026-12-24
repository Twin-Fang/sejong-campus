package com.twinfang.sejongcampus.notification.application.dto.response;

import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import java.time.LocalDate;
import java.util.Arrays;

/** 하루 동안 한 도메인에서 보낸 알림. waiting은 다시 보낼 것이다 */
public record NotificationStatResponse(LocalDate day, String domain, int total, int sent, int noDevice, int failed, int waiting) {

  // 화면에 보일 이름
  public String getLabel() {
    return Arrays.stream(NotificationDomain.values()).filter(value -> value.name().equals(domain)).findFirst()
        .map(NotificationDomain::getLabel).orElse(domain);
  }
}
