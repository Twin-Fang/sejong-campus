package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotNull;

public record ClubEventAnswerRequest(@NotNull(message = "참석할지 골라 주세요.") Boolean attending) {
}
