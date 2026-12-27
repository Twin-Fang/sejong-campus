package com.twinfang.sejongcampus.game.application.dto.request;

import jakarta.validation.constraints.NotNull;

public record GameEnabledRequest(@NotNull Boolean enabled) {
}
