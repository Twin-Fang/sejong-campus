package com.twinfang.sejongcampus.notice.application.dto.request;

import com.twinfang.sejongcampus.member.core.Interest;
import jakarta.validation.constraints.NotNull;
import java.time.LocalDate;
import java.util.UUID;

public record NoticeReclassifyRequest(@NotNull UUID id, @NotNull Interest category, LocalDate applyStart, LocalDate applyEnd) {
}
