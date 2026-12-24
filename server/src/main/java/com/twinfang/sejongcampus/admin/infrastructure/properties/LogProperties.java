package com.twinfang.sejongcampus.admin.infrastructure.properties;

import jakarta.validation.constraints.NotNull;
import java.nio.file.Path;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.validation.annotation.Validated;

/** 서버, 워커, 웹의 로그 폴더가 모인 곳이다. 그 아래는 연/월/일.log로 나뉜다 */
@Validated
@ConfigurationProperties("app.log")
public record LogProperties(@NotNull Path rootDir) {

}
