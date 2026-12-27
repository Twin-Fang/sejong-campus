package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatReactionType;

public record ChatReactionCountResponse(ChatReactionType type, int count) {
}
