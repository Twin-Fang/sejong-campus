package com.twinfang.sejongcampus.official.application.dto.request;

import jakarta.validation.constraints.NotNull;

public record OfficialNotifiedRequest(@NotNull Boolean notified) {
}
