package com.twinfang.sejongcampus.admin.application.dto.response;

import com.twinfang.sejongcampus.admin.infrastructure.entity.SettingHistory;
import java.time.Instant;

public record SettingHistoryResponse(String id, String value, Instant changedAt, String changedBy) {

  public static SettingHistoryResponse of(SettingHistory history, boolean secret) {
    return new SettingHistoryResponse(String.valueOf(history.getId()), secret ? null : history.getValue(),
        history.getChangedAt(), history.getChangedBy());
  }
}
