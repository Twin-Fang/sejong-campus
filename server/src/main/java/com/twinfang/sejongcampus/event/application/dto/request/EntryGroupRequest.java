package com.twinfang.sejongcampus.event.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record EntryGroupRequest(
    @NotBlank(message = "단체 이름을 적어 주세요.") @Size(max = 50, message = "단체 이름은 50자까지 쓸 수 있어요.") String name) {
}
