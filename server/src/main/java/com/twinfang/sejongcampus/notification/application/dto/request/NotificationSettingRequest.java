package com.twinfang.sejongcampus.notification.application.dto.request;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notification.core.NotificationOption;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.Map;

// 비어 있는 항목은 바꾸지 않는다. options와 interests는 바꿀 것만, keywords는 전체 목록을 보낸다
public record NotificationSettingRequest(
    Boolean enabled,
    Map<NotificationOption, @NotNull Boolean> options,
    Map<Interest, @NotNull Boolean> interests,
    @Size(max = 10, message = "키워드는 10개까지 등록할 수 있어요.")
    List<@Size(min = 2, max = 20, message = "키워드는 2자부터 20자까지 적어 주세요.") String> keywords) {

  public NotificationSettingRequest {
    if (keywords != null) {
      keywords = keywords.stream().map(String::strip).distinct().toList();
    }
  }
}
