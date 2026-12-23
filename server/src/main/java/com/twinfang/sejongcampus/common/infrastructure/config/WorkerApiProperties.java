package com.twinfang.sejongcampus.common.infrastructure.config;

import jakarta.validation.constraints.NotBlank;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.validation.annotation.Validated;

@Validated
@ConfigurationProperties("app.worker")
public record WorkerApiProperties(@NotBlank String apiKey, @NotBlank String baseUrl) {
}
