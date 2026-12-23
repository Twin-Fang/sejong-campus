package com.twinfang.sejongcampus.admin.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record SettingRollbackRequest(@NotBlank String historyId) {
}
