package com.twinfang.sejongcampus.search.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record NoticeChunkRequest(@NotBlank String content, @NotNull @Size(min = 768, max = 768) float[] embedding) {
}
