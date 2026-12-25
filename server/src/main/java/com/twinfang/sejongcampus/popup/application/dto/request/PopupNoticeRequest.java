package com.twinfang.sejongcampus.popup.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.Instant;

// url은 바깥 주소나 앱 화면의 주소(/로 시작)다. 비우면 링크가 없다
public record PopupNoticeRequest(
    @NotBlank(message = "제목을 적어 주세요.") @Size(max = 40, message = "제목은 40자까지 적을 수 있어요.") String title,
    @NotBlank(message = "내용을 적어 주세요.") @Size(max = 300, message = "내용은 300자까지 적을 수 있어요.") String body,
    @NotNull @Size(max = 500, message = "링크는 500자까지 적을 수 있어요.")
    @Pattern(regexp = "|https://\\S+|/(?!/)\\S*", message = "링크는 https://나 /로 시작하게 적어 주세요.") String url,
    @NotNull Instant startsAt,
    @NotNull Instant endsAt,
    boolean enabled) {
}
