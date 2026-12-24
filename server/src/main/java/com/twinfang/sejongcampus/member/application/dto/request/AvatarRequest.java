package com.twinfang.sejongcampus.member.application.dto.request;

import com.twinfang.sejongcampus.member.core.Avatar;
import jakarta.validation.constraints.NotNull;

public record AvatarRequest(@NotNull(message = "캐릭터를 골라 주세요.") Avatar avatar) {
}
