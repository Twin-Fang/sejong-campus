package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.ClubGrade;
import jakarta.validation.constraints.NotNull;

public record ClubManagerRequest(@NotNull(message = "권한을 골라 주세요.") ClubGrade grade) {
}
