package com.twinfang.sejongcampus.auth.infrastructure.config;

import com.nimbusds.jose.jwk.source.ImmutableSecret;
import com.twinfang.sejongcampus.auth.infrastructure.properties.AuthProperties;
import java.nio.charset.StandardCharsets;
import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;

@Configuration
public class JwtConfig {

  private static final int MINIMUM_SECRET_BYTE_LENGTH = 32;

  @Bean
  public SecretKey jwtSecretKey(AuthProperties authProperties) {
    byte[] secretBytes = authProperties.jwtSecret().getBytes(StandardCharsets.UTF_8);
    if (secretBytes.length < MINIMUM_SECRET_BYTE_LENGTH) {
      // 검증 애너테이션은 실패 시 값을 출력하므로 직접 확인한다
      throw new IllegalStateException("app.auth.jwt-secret은 32바이트 이상이어야 합니다");
    }
    return new SecretKeySpec(secretBytes, "HmacSHA256");
  }

  @Bean
  public JwtEncoder jwtEncoder(SecretKey jwtSecretKey) {
    return new NimbusJwtEncoder(new ImmutableSecret<>(jwtSecretKey));
  }

  @Bean
  public JwtDecoder jwtDecoder(SecretKey jwtSecretKey) {
    return NimbusJwtDecoder.withSecretKey(jwtSecretKey).macAlgorithm(MacAlgorithm.HS256).build();
  }
}
