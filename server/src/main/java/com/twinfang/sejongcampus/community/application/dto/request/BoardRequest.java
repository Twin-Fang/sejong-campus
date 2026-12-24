package com.twinfang.sejongcampus.community.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record BoardRequest(
    @NotBlank(message = "게시판 이름을 적어 주세요.") @Size(max = 20, message = "이름은 20자까지 쓸 수 있어요.") String name,
    @NotNull @Size(max = 100, message = "설명은 100자까지 쓸 수 있어요.") String description) {
}
