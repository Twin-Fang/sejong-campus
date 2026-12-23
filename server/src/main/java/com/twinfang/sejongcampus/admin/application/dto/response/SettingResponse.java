package com.twinfang.sejongcampus.admin.application.dto.response;

import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.admin.core.SettingType;
import com.twinfang.sejongcampus.admin.infrastructure.entity.Setting;
import java.time.Instant;
import java.util.List;

public record SettingResponse(String key, String group, String label, String description, SettingType type,
    String value, boolean configured, List<String> options, Integer min, Integer max, String warning,
    Instant updatedAt, String updatedBy) {

  // 저장한 값이 없으면 stored는 null이다
  public static SettingResponse of(SettingDefinition definition, Setting stored, List<String> options) {
    boolean secret = definition.getType() == SettingType.SECRET;
    String value = stored == null ? definition.getDefaultValue() : stored.getValue();
    return new SettingResponse(definition.getKey(), definition.getGroup(), definition.getLabel(),
        definition.getDescription(), definition.getType(), secret ? null : value, value != null,
        options, definition.getMin(), definition.getMax(), definition.getWarning(),
        stored == null ? null : stored.getUpdatedAt(), stored == null ? null : stored.getUpdatedBy());
  }
}
