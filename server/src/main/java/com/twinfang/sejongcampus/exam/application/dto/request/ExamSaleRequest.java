package com.twinfang.sejongcampus.exam.application.dto.request;

import jakarta.validation.constraints.NotNull;

public record ExamSaleRequest(@NotNull Boolean onSale) {
}
