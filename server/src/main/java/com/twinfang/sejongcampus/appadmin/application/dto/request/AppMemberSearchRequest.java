package com.twinfang.sejongcampus.appadmin.application.dto.request;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

public record AppMemberSearchRequest(@NotNull String query, boolean suspendedOnly, @Min(0) int page) {
}
