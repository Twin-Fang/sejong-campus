package com.twinfang.sejongcampus.mcp.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record McpConsentRequest(@NotBlank String state, @NotNull Boolean allowed) {
}
