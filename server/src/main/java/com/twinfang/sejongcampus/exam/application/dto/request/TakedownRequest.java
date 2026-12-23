package com.twinfang.sejongcampus.exam.application.dto.request;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;

public record TakedownRequest(
    @NotNull UUID materialId,
    @NotBlank(message = "이름을 적어 주세요.") @Size(max = 50) String name,
    @NotBlank(message = "이메일을 적어 주세요.") @Email(message = "이메일 주소를 확인해 주세요.") @Size(max = 100) String email,
    @NotBlank(message = "삭제를 요청하는 이유를 적어 주세요.") @Size(max = 500) String reason) {
}
