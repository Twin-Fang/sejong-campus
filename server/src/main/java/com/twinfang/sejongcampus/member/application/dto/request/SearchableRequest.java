package com.twinfang.sejongcampus.member.application.dto.request;

import jakarta.validation.constraints.NotNull;

public record SearchableRequest(@NotNull Boolean searchable) {
}
