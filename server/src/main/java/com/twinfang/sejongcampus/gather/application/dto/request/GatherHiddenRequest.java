package com.twinfang.sejongcampus.gather.application.dto.request;

import jakarta.validation.constraints.NotNull;

public record GatherHiddenRequest(@NotNull Boolean hidden) {
}
