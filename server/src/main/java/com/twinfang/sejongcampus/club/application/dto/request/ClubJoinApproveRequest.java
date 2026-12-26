package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

public record ClubJoinApproveRequest(
    @NotEmpty(message = "승인할 학생을 골라 주세요.") @Size(max = 500, message = "한 번에 500명까지 승인할 수 있어요.") List<@NotNull UUID> ids) {
}
