package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** 비우면 메모를 지운다 */
public record RecruitMemoRequest(
    @NotNull(message = "메모를 적어 주세요.") @Size(max = 1000, message = "메모는 1,000자까지 쓸 수 있어요.") String memo) {
}
