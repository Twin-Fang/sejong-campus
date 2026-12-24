package com.twinfang.sejongcampus.space.infrastructure.properties;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

// 주소는 학교에 보내지 않고 확인할 때만 바꾼다
@ConfigurationProperties("app.library")
public record LibraryProperties(
    @DefaultValue("https://library.sejong.ac.kr") String siteUrl,
    @DefaultValue("https://libseat.sejong.ac.kr/mobile/MA") String seatUrl) {
}
