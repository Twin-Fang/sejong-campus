package com.twinfang.sejongcampus.showcase.application.dto.request;

import com.twinfang.sejongcampus.common.core.WebLink;
import com.twinfang.sejongcampus.showcase.core.ShowcaseCategory;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.UUID;

public record ShowcaseRequest(
    @NotBlank(message = "서비스 이름을 적어 주세요.") @Size(max = 30, message = "서비스 이름은 30자까지 쓸 수 있어요.") String name,
    @NotBlank(message = "한 줄 소개를 적어 주세요.") @Size(max = 60, message = "한 줄 소개는 60자까지 쓸 수 있어요.") String summary,
    @NotBlank(message = "자세한 소개를 적어 주세요.") @Size(max = 2000, message = "자세한 소개는 2,000자까지 쓸 수 있어요.") String description,
    @NotNull(message = "분야를 골라 주세요.") ShowcaseCategory category,
    @NotBlank(message = "만든 사람이나 팀 이름을 적어 주세요.") @Size(max = 30, message = "만든 사람이나 팀 이름은 30자까지 쓸 수 있어요.") String maker,
    @Pattern(regexp = WebLink.PATTERN, message = WebLink.MESSAGE) @Size(max = 500, message = "주소는 500자까지 쓸 수 있어요.") String webUrl,
    @Pattern(regexp = WebLink.PATTERN, message = WebLink.MESSAGE) @Size(max = 500, message = "주소는 500자까지 쓸 수 있어요.") String appUrl,
    @NotNull(message = "포스터 색을 골라 주세요.") @Pattern(regexp = "#[0-9A-Fa-f]{6}", message = "포스터 색을 다시 골라 주세요.") String color,
    UUID imageFileId) {

  public ShowcaseRequest {
    webUrl = WebLink.blankToNull(webUrl);
    appUrl = WebLink.blankToNull(appUrl);
  }

  @AssertTrue(message = "웹이나 앱 주소를 하나 이상 적어 주세요.")
  public boolean isLinked() {
    return webUrl != null || appUrl != null;
  }
}
