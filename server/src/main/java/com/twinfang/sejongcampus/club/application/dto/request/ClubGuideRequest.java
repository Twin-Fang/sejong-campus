package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record ClubGuideRequest(
    @NotBlank(message = "제목을 적어 주세요.") @Size(max = 60, message = "제목은 60자까지 쓸 수 있어요.") String title,
    @NotBlank(message = "내용을 적어 주세요.") @Size(max = 2000, message = "내용은 2,000자까지 쓸 수 있어요.") String content,
    @NotNull @Valid ClubAudienceRequest audience) {
}
