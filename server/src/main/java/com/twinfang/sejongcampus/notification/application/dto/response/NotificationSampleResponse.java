package com.twinfang.sejongcampus.notification.application.dto.response;

import com.twinfang.sejongcampus.notification.core.NotificationDomain;

/** 실제로 보내는 문구와 열 화면의 예시. path가 null이면 알림 상세를 연다 */
public record NotificationSampleResponse(String code, NotificationDomain domain, String label, String title, String body, String path) {

  // 화면에 묶어 보일 이름
  public String getDomainLabel() {
    return domain.getLabel();
  }
}
