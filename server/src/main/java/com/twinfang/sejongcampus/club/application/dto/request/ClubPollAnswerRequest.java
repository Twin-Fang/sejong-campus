package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** 고른 보기 전부. 전에 고른 것을 대신한다 */
public record ClubPollAnswerRequest(
    @NotEmpty(message = "하나 이상 골라 주세요.") @Size(max = 10, message = "보기를 다시 골라 주세요.") List<@NotNull UUID> optionIds) {
}
