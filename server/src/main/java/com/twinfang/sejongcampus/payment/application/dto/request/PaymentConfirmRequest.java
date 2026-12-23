package com.twinfang.sejongcampus.payment.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;

public record PaymentConfirmRequest(@NotNull UUID orderId, @NotBlank @Size(max = 200) String paymentKey, @NotNull Integer amount) {
}
