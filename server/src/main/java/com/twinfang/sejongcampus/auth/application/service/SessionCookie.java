package com.twinfang.sejongcampus.auth.application.service;

import com.twinfang.sejongcampus.auth.infrastructure.properties.AuthProperties;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseCookie;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class SessionCookie {

  public static final String NAME = "cg_session";

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final AccessTokenService accessTokenService;
  private final AuthProperties authProperties;

  public String issue(UUID memberId) {
    Instant expiresAt = semesterEnd(LocalDate.now(SEOUL)).atStartOfDay(SEOUL).toInstant();
    return build(accessTokenService.issue(memberId, expiresAt), Duration.between(Instant.now(), expiresAt));
  }

  public String expire() {
    return build("", Duration.ZERO);
  }

  // 학기는 3월 1일과 9월 1일 0시에 바뀐다
  private LocalDate semesterEnd(LocalDate today) {
    return Stream.of(LocalDate.of(today.getYear(), 3, 1), LocalDate.of(today.getYear(), 9, 1))
        .filter(today::isBefore)
        .findFirst()
        .orElseGet(() -> LocalDate.of(today.getYear() + 1, 3, 1));
  }

  private String build(String value, Duration maxAge) {
    return ResponseCookie.from(NAME, value)
        .httpOnly(true)
        .secure(authProperties.secureCookie())
        .sameSite("Lax")
        .path("/")
        .maxAge(maxAge)
        .build()
        .toString();
  }
}
