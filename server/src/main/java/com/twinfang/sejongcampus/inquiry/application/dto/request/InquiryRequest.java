package com.twinfang.sejongcampus.inquiry.application.dto.request;

import com.twinfang.sejongcampus.inquiry.core.InquiryType;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** environment는 오류 제보에만 있다. 화면에 보여 준 글자를 그대로 받는다 */
public record InquiryRequest(
    @NotNull(message = "문의 종류를 골라 주세요.") InquiryType type,
    @NotBlank(message = "내용을 적어 주세요.") @Size(max = 2000, message = "내용은 2,000자까지 쓸 수 있어요.") String content,
    @NotNull List<@NotNull UUID> imageFileIds,
    @Valid Environment environment) {

  public InquiryRequest {
    content = content == null ? null : content.strip();
    imageFileIds = imageFileIds == null ? List.of() : imageFileIds;
    environment = type == InquiryType.BUG ? environment : null;
  }

  /** client는 앱 버전이나 브라우저, screen은 보던 화면의 이름이다. 알 수 없는 것은 비운다 */
  public record Environment(@Size(max = 50) String client, @Size(max = 100) String device, @Size(max = 100) String screen) {
  }
}
