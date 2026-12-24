package com.twinfang.sejongcampus.notification.application.dto.request;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.LocalTime;
import java.util.List;
import java.util.Map;

/**
 * 비어 있는 항목은 바꾸지 않는다. domains와 kinds는 바꿀 것만, keywords는 전체 목록을 보낸다.
 * options와 interests는 이전 앱이 쓰는 이름이다
 */
public record NotificationSettingRequest(
    Boolean enabled,
    Map<NotificationDomain, @NotNull Boolean> domains,
    Map<NotificationKind, @NotNull Boolean> kinds,
    @Valid Quiet quiet,
    Map<NotificationKind, @NotNull Boolean> options,
    Map<Interest, @NotNull Boolean> interests,
    @Size(max = 10, message = "키워드는 10개까지 등록할 수 있어요.")
    List<@Size(min = 2, max = 20, message = "키워드는 2자부터 20자까지 적어 주세요.") String> keywords) {

  public NotificationSettingRequest {
    if (keywords != null) {
      keywords = keywords.stream().map(String::strip).distinct().toList();
    }
  }

  public record Quiet(@NotNull Boolean enabled, @NotNull LocalTime start, @NotNull LocalTime end) {

    @AssertTrue(message = "시작과 끝은 서로 다른 시각이어야 해요.")
    public boolean isRange() {
      return start == null || !start.equals(end);
    }
  }
}
