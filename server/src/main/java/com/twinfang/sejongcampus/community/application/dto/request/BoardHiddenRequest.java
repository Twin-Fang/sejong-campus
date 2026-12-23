package com.twinfang.sejongcampus.community.application.dto.request;

import jakarta.validation.constraints.NotNull;

public record BoardHiddenRequest(@NotNull Boolean hidden) {
}
