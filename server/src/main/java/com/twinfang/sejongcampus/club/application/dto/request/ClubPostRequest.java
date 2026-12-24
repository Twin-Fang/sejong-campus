package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.ClubPostType;
import com.twinfang.sejongcampus.common.core.WebLink;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.util.UUID;

public record ClubPostRequest(
    @NotNull(message = "모집 글인지 소식인지 골라 주세요.") ClubPostType type,
    @NotBlank(message = "제목을 적어 주세요.") @Size(max = 60, message = "제목은 60자까지 쓸 수 있어요.") String title,
    @NotNull(message = "내용을 적어 주세요.") @Size(max = 3000, message = "내용은 3,000자까지 쓸 수 있어요.") String content,
    LocalDate startsOn,
    LocalDate endsOn,
    @Size(max = 100, message = "대상은 100자까지 쓸 수 있어요.") String target,
    @Size(max = 300, message = "지원 방법은 300자까지 쓸 수 있어요.") String applyMethod,
    @Pattern(regexp = WebLink.PATTERN, message = WebLink.MESSAGE) @Size(max = 500, message = "주소는 500자까지 쓸 수 있어요.") String linkUrl,
    UUID imageFileId) {

  public ClubPostRequest {
    linkUrl = WebLink.blankToNull(linkUrl);
  }

  @AssertTrue(message = "모집을 시작하는 날을 골라 주세요.")
  public boolean isScheduled() {
    return type != ClubPostType.RECRUIT || startsOn != null;
  }

  @AssertTrue(message = "지원 방법이나 지원 링크를 적어 주세요.")
  public boolean isApplicable() {
    return type != ClubPostType.RECRUIT || linkUrl != null || (applyMethod != null && !applyMethod.isBlank());
  }

  @AssertTrue(message = "끝나는 날은 시작하는 날과 같거나 뒤여야 해요.")
  public boolean isOrdered() {
    return startsOn == null || endsOn == null || !endsOn.isBefore(startsOn);
  }
}
