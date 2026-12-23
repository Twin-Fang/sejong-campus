package com.twinfang.sejongcampus.admin.infrastructure.properties;

import org.springframework.boot.context.properties.ConfigurationProperties;

// 값이 없어도 서버는 켜져야 하므로 검증하지 않는다. 계정이 없으면 로그인만, 키가 없으면 비밀 값 저장만 거절한다
@ConfigurationProperties("app.admin")
public record AdminProperties(String username, String password, String settingsKey) {
}
