package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotNull;
import java.util.UUID;

public record ClubEventReceiptRequest(@NotNull(message = "송금 캡처를 올려 주세요.") UUID receiptId) {
}
