package com.twinfang.sejongcampus.community.application.dto.request;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

public record RestrictionRequest(@NotNull @Min(1) @Max(365) Integer days) {
}
