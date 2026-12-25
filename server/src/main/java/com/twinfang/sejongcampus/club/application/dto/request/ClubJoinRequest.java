package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record ClubJoinRequest(@NotBlank(message = "초대 링크를 다시 확인해 주세요.") String code) {
}
