package com.twinfang.sejongcampus.invite.application.dto.request;

import jakarta.validation.constraints.NotNull;

public record InviteCodeRequest(@NotNull String code) {
}
