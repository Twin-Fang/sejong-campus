package com.twinfang.sejongcampus.member.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

public record UpdateInterestsRequest(
    @NotNull(message = "관심 분야를 입력해 주세요")
    @Size(max = 20, message = "관심 분야는 20개까지 입력할 수 있습니다")
    List<@NotBlank(message = "빈 관심 분야는 입력할 수 없습니다")
        @Size(max = 50, message = "관심 분야는 50자까지 입력할 수 있습니다") String> interests
) {
}
