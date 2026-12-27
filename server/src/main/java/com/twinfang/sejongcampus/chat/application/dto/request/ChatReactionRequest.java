package com.twinfang.sejongcampus.chat.application.dto.request;

import com.twinfang.sejongcampus.chat.core.ChatReactionType;
import jakarta.validation.constraints.NotNull;

public record ChatReactionRequest(@NotNull ChatReactionType type) {
}
