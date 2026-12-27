package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** reason이 비어 있으면 기본 글을 보낸다 */
public record ClubJoinRejectRequest(
    @NotEmpty(message = "거절할 학생을 골라 주세요.") @Size(max = 500, message = "한 번에 500명까지 거절할 수 있어요.") List<@NotNull UUID> ids,
    @Size(max = 200, message = "거절하는 이유는 200자까지 적을 수 있어요.") String reason) {
}
