package com.twinfang.sejongcampus.admin.application.service;

import com.nimbusds.jose.jwk.source.ImmutableSecret;
import com.twinfang.sejongcampus.auth.infrastructure.properties.AuthProperties;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.time.Duration;
import java.time.Instant;
import javax.crypto.Mac;
import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.http.ResponseCookie;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimValidator;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.security.oauth2.jwt.JwtValidators;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.stereotype.Component;

// 학생 토큰과 서명 키를 나눠 서로의 API가 열리지 않게 한다. 키를 빈으로 두면 학생용 디코더와 겹쳐 여기서만 만든다
@Component
public class AdminSession {

  public static final String COOKIE_NAME = "cg_admin_session";

  private static final Duration LIFETIME = Duration.ofHours(12);
  private static final String ROLE_CLAIM = "role";
  private static final String ROLE = "admin";
  // 권한을 확인하지 않는 이전 버전의 서버가 이 토큰을 받지 않게 역할의 이름을 나눈다
  private static final String STUDENT_ROLE = "student-admin";

  private final boolean secureCookie;
  private final JwtEncoder encoder;
  private final JwtDecoder decoder;

  public AdminSession(AuthProperties authProperties) throws GeneralSecurityException {
    Mac mac = Mac.getInstance("HmacSHA256");
    mac.init(new SecretKeySpec(authProperties.jwtSecret().getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
    SecretKey key = new SecretKeySpec(mac.doFinal(ROLE.getBytes(StandardCharsets.UTF_8)), "HmacSHA256");
    NimbusJwtDecoder jwtDecoder = NimbusJwtDecoder.withSecretKey(key).macAlgorithm(MacAlgorithm.HS256).build();
    jwtDecoder.setJwtValidator(new DelegatingOAuth2TokenValidator<>(
        JwtValidators.createDefault(), new JwtClaimValidator<String>(ROLE_CLAIM, role -> ROLE.equals(role) || STUDENT_ROLE.equals(role))));
    this.decoder = jwtDecoder;
    this.encoder = new NimbusJwtEncoder(new ImmutableSecret<>(key));
    this.secureCookie = authProperties.secureCookie();
  }

  public JwtDecoder decoder() {
    return decoder;
  }

  public String issueCookie(String subject) {
    Instant issuedAt = Instant.now();
    JwtClaimsSet claims = JwtClaimsSet.builder()
        .subject(subject)
        .claim(ROLE_CLAIM, AdminAuthService.memberId(subject).isPresent() ? STUDENT_ROLE : ROLE)
        .issuedAt(issuedAt)
        .expiresAt(issuedAt.plus(LIFETIME))
        .build();
    JwsHeader header = JwsHeader.with(MacAlgorithm.HS256).build();
    return cookie(encoder.encode(JwtEncoderParameters.from(header, claims)).getTokenValue(), LIFETIME);
  }

  public String expireCookie() {
    return cookie("", Duration.ZERO);
  }

  private String cookie(String value, Duration maxAge) {
    return ResponseCookie.from(COOKIE_NAME, value)
        .httpOnly(true)
        .secure(secureCookie)
        .sameSite("Lax")
        .path("/api/admin")
        .maxAge(maxAge)
        .build()
        .toString();
  }
}
