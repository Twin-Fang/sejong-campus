package com.twinfang.sejongcampus.app.application.dto.response;

import java.time.OffsetDateTime;

// 스토어에 나간 옛 앱도 읽으므로 필드를 지우거나 이름을 바꾸지 않는다
public record AppStatusResponse(Platform ios, Platform android, Maintenance maintenance) {

  // 스토어 주소를 등록하지 않았으면 storeUrl은 null이다
  // schoolAppUrl은 세종대 앱을 여는 주소다. 등록하지 않았거나 주소 없이 여는 안드로이드면 null이다
  public record Platform(String minVersion, String storeUrl, String updateMessage, String schoolAppUrl) {
  }

  // 끝나는 시각을 정하지 않았으면 endsAt은 null이다
  public record Maintenance(boolean enabled, String message, OffsetDateTime endsAt) {
  }
}
