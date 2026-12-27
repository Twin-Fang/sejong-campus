package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** 행사에 초대할 동아리 */
public record ClubEventClubsRequest(
    @NotEmpty(message = "초대할 동아리를 골라 주세요.") @Size(max = 20, message = "동아리는 20곳까지 초대할 수 있어요.") List<@NotNull UUID> clubIds) {
}
