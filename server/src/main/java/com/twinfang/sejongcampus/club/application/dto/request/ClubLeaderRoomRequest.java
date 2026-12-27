package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record ClubLeaderRoomRequest(
    @NotBlank(message = "채팅방 이름을 적어 주세요.") @Size(max = 30, message = "채팅방 이름은 30자까지 쓸 수 있어요.") String name,
    @NotNull @Valid ClubAudienceRequest audience) {
}
