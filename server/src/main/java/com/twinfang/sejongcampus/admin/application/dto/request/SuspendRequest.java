package com.twinfang.sejongcampus.admin.application.dto.request;

import com.twinfang.sejongcampus.member.core.SuspensionScope;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

// days가 null이면 영구 정지다
public record SuspendRequest(
    @NotNull SuspensionScope scope,
    @Min(1) @Max(365) Integer days,
    @NotBlank(message = "정지하는 까닭을 적어 주세요.") @Size(max = 200, message = "까닭은 200자까지 적을 수 있어요.") String reason) {
}
