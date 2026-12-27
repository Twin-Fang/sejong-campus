package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** 회장단 가운데 누구인지. clubIds가 null이면 모든 동아리다 */
public record ClubAudienceRequest(
    @NotNull Boolean presidentOnly,
    @Size(min = 1, max = 500, message = "동아리를 골라 주세요.") List<@NotNull UUID> clubIds) {
}
