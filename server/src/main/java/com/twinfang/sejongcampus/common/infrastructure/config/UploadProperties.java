package com.twinfang.sejongcampus.common.infrastructure.config;

import jakarta.validation.constraints.NotNull;
import java.nio.file.Path;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.validation.annotation.Validated;

// 배포 서버에서 컨테이너에 연결한 폴더라 다시 배포해도 파일이 남는다
@Validated
@ConfigurationProperties("app.upload")
public record UploadProperties(@NotNull Path directory) {
}
