package com.twinfang.sejongcampus.notice.infrastructure.entity;

import jakarta.validation.constraints.NotBlank;

public record NoticeAttachment(@NotBlank String name, @NotBlank String url) {
}
