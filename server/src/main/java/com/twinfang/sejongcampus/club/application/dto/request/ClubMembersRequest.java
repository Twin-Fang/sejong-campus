package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Size;
import java.util.List;

public record ClubMembersRequest(
    @NotEmpty(message = "학번을 적어 주세요.") @Size(max = 500, message = "한 번에 500명까지 넣을 수 있어요.") List<@NotBlank String> studentIds) {
}
