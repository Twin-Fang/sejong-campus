package com.twinfang.sejongcampus.notice.application.dto.request;

import jakarta.validation.constraints.NotNull;
import java.util.UUID;

public record SourceCheckRequest(@NotNull UUID id, @NotNull Boolean gone) {
}
