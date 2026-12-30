package com.twinfang.sejongcampus.invite.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record InviteTakeBackRequest(@NotBlank @Size(max = 100) String reason) {
}
