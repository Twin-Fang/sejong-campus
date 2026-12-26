package com.twinfang.sejongcampus.emoticon.application.dto.request;

import jakarta.validation.constraints.NotNull;
import java.util.List;
import java.util.UUID;

public record EmoticonOrderRequest(@NotNull List<@NotNull UUID> packIds) {
}
