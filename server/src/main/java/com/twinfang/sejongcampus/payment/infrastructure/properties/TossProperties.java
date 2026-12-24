package com.twinfang.sejongcampus.payment.infrastructure.properties;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

// 키는 관리자 설정에서 넣는다. 주소는 결제사 없이 확인할 때만 바꾼다
@ConfigurationProperties("app.toss")
public record TossProperties(@DefaultValue("https://api.tosspayments.com") String baseUrl) {
}
