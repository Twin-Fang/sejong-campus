package com.twinfang.sejongcampus.event.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record EntryGroupManagerRequest(@NotBlank(message = "학번을 적어 주세요.") String studentId) {
}
