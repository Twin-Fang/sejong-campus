package com.twinfang.sejongcampus.todo.application.dto.request;

import jakarta.validation.constraints.NotNull;

public record TodoSettingRequest(@NotNull(message = "마감을 볼지 골라 주세요.") Boolean showDeadlines) {
}
