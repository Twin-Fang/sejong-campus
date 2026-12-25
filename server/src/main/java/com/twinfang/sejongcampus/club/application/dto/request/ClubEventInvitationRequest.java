package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotNull;

/** false면 거절하거나, 수락한 행사에서 빠진다 */
public record ClubEventInvitationRequest(@NotNull(message = "함께할지 골라 주세요.") Boolean accepted) {
}
