package com.twinfang.sejongcampus.auth.application.service;

import java.time.Duration;
import java.time.Instant;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class AccessTokenService {

  private static final Duration ACCESS_TOKEN_TTL = Duration.ofDays(7);

  private final JwtEncoder jwtEncoder;

  public String issue(UUID memberId) {
    Instant issuedAt = Instant.now();
    JwtClaimsSet claims = JwtClaimsSet.builder()
        .subject(memberId.toString())
        .issuedAt(issuedAt)
        .expiresAt(issuedAt.plus(ACCESS_TOKEN_TTL))
        .build();
    // 인코더의 기본 알고리즘이 RS256이라 HS256을 헤더에 명시한다
    JwsHeader header = JwsHeader.with(MacAlgorithm.HS256).build();
    return jwtEncoder.encode(JwtEncoderParameters.from(header, claims)).getTokenValue();
  }
}
