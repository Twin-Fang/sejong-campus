package com.twinfang.sejongcampus.notice.application.dto.request;

import com.twinfang.sejongcampus.notice.infrastructure.entity.NoticeAttachment;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.time.LocalDate;
import java.util.List;

public record NoticeUpsertRequest(
    @NotBlank String category,
    @NotBlank String articleNo,
    @NotBlank String title,
    // 이미지로만 된 공지는 본문이 빈 문자열이다
    @NotNull String content,
    @NotNull String department,
    @NotNull LocalDate publishedAt,
    @NotBlank String url,
    @NotNull List<@Valid NoticeAttachment> attachments) {
}
