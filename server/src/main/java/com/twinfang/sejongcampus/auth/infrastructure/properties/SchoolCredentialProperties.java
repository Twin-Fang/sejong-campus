package com.twinfang.sejongcampus.auth.infrastructure.properties;

import org.springframework.boot.context.properties.ConfigurationProperties;

// base64로 적은 32바이트 키. 비어 있으면 비밀번호를 저장하지 않는다
@ConfigurationProperties("app.school-credential")
public record SchoolCredentialProperties(String key) {

  // 객체가 로그에 찍혀도 값이 남지 않게 한다
  @Override
  public String toString() {
    return "SchoolCredentialProperties";
  }
}
