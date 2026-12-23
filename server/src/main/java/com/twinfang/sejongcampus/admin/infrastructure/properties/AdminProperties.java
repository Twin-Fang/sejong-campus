package com.twinfang.sejongcampus.admin.infrastructure.properties;

import java.util.List;
import org.springframework.boot.context.properties.ConfigurationProperties;

// 값이 없어도 서버는 켜져야 하므로 검증하지 않는다. 계정이 없으면 로그인만, 키가 없으면 비밀 값 저장만 거절한다
@ConfigurationProperties("app.admin")
public record AdminProperties(List<Account> accounts, String settingsKey) {

  public AdminProperties {
    accounts = accounts == null ? List.of() : accounts;
  }

  public record Account(String username, String password, String name) {

    // 객체가 로그에 찍혀도 값이 남지 않게 한다
    @Override
    public String toString() {
      return "Account";
    }
  }
}
