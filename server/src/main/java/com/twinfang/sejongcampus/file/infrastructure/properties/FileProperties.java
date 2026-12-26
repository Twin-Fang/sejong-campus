package com.twinfang.sejongcampus.file.infrastructure.properties;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.nio.file.Path;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.util.StringUtils;
import org.springframework.validation.annotation.Validated;

/** 저장소를 옮길 때 바뀌는 값이다. publicBaseUrl 뒤에 DB의 storage_key를 붙이면 파일 주소가 된다 */
@Validated
@ConfigurationProperties("app.file")
public record FileProperties(@NotNull Path rootDir, @NotBlank String publicBaseUrl) {

  public String publicUrl(String storageKey) {
    return StringUtils.trimTrailingCharacter(publicBaseUrl, '/') + "/" + storageKey;
  }
}
