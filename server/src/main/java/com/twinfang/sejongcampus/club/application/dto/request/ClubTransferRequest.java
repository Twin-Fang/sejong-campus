package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotBlank;

public record ClubTransferRequest(@NotBlank(message = "받을 사람의 코드를 적어 주세요.") String code) {
}
