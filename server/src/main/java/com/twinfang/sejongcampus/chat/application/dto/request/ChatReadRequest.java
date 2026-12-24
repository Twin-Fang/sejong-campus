package com.twinfang.sejongcampus.chat.application.dto.request;

import jakarta.validation.constraints.Min;

public record ChatReadRequest(@Min(0) long seq) {
}
