package com.twinfang.sejongcampus.promotion.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Size;
import java.util.List;

public record GifticonCodesRequest(
    @NotEmpty(message = "번호를 한 줄에 하나씩 적어 주세요.") @Size(max = 1000, message = "한 번에 1,000개까지 올릴 수 있어요.")
    List<@NotBlank(message = "빈 줄을 지워 주세요.") @Size(min = 8, max = 60, message = "번호는 8자부터 60자까지 올릴 수 있어요.") String> codes) {

  // 번호가 로그에 남지 않게 한다
  @Override
  public String toString() {
    return "GifticonCodesRequest[" + (codes == null ? 0 : codes.size()) + "]";
  }
}
