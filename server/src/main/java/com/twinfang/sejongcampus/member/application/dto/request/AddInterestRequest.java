package com.twinfang.sejongcampus.member.application.dto.request;

import com.twinfang.sejongcampus.member.core.Interest;
import jakarta.validation.constraints.NotNull;

public record AddInterestRequest(@NotNull Interest code) {
}
