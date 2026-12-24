package com.twinfang.sejongcampus.chat.application.dto.request;

import jakarta.validation.constraints.NotNull;

public record ChatMutedRequest(@NotNull Boolean muted) {
}
