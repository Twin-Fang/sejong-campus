package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.common.core.WebLink;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.UUID;

public record ClubIntroductionRequest(
    @NotBlank(message = "한 줄 소개를 적어 주세요.") @Size(max = 60, message = "한 줄 소개는 60자까지 쓸 수 있어요.") String summary,
    @Size(max = 2000, message = "소개는 2,000자까지 쓸 수 있어요.") String description,
    @Size(max = 60, message = "모임은 60자까지 쓸 수 있어요.") String meeting,
    @Size(max = 60, message = "회비는 60자까지 쓸 수 있어요.") String fee,
    @Pattern(regexp = WebLink.PATTERN, message = WebLink.MESSAGE) @Size(max = 500, message = "주소는 500자까지 쓸 수 있어요.") String channelUrl,
    UUID logoFileId) {

  public ClubIntroductionRequest {
    channelUrl = WebLink.blankToNull(channelUrl);
  }
}
