package com.twinfang.sejongcampus.mission.application.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record MissionCodeRequest(@NotBlank(message = "코드를 적어 주세요.") @Size(max = 20, message = "코드를 다시 확인해 주세요.") String code) {
}
