package com.twinfang.sejongcampus.appadmin.application.dto.request;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import java.util.Map;

/** 바꿀 설정만 담는다. 함께 보낸 것은 모두 바뀌거나 모두 그대로다 */
public record AppSettingsUpdateRequest(@NotEmpty(message = "바꿀 설정을 골라 주세요.") Map<String, @NotNull String> values) {
}
