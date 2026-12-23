package com.twinfang.sejongcampus.member.core;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import java.math.BigDecimal;

public record Language(@NotBlank String test, @NotNull @PositiveOrZero BigDecimal score) {
}
