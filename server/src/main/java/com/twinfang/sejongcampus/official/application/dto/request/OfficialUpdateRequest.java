package com.twinfang.sejongcampus.official.application.dto.request;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/** 운영자가 고치는 소개와 로고. logoFileId가 null이면 로고를 그대로 둔다 */
public record OfficialUpdateRequest(
    @NotNull @Size(max = 150, message = "소개는 150자까지 쓸 수 있어요.") String introduction,
    UUID logoFileId) {
}
