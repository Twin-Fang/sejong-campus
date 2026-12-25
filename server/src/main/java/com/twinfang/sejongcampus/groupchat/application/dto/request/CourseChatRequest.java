package com.twinfang.sejongcampus.groupchat.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record CourseChatRequest(@NotBlank String courseNumber, @NotBlank String section) {
}
