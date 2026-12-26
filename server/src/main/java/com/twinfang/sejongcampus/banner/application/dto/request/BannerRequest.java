package com.twinfang.sejongcampus.banner.application.dto.request;

import com.twinfang.sejongcampus.banner.core.BannerArt;
import com.twinfang.sejongcampus.banner.core.BannerPlace;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.util.Set;

// url은 바깥 주소나 우리 화면의 주소(/로 시작)다
public record BannerRequest(
    @NotNull @Size(max = 14, message = "작은 글은 14자까지 적을 수 있어요.") String smallText,
    @NotBlank(message = "큰 글을 적어 주세요.") @Size(max = 28, message = "큰 글은 28자까지 적을 수 있어요.") String title,
    @NotNull BannerArt art,
    @NotNull @Size(max = 500, message = "주소는 500자까지 적을 수 있어요.")
    @Pattern(regexp = "https://\\S+|/(?!/)\\S*", message = "누르면 갈 곳은 https://나 /로 시작하게 적어 주세요.") String url,
    @NotEmpty(message = "보일 자리를 골라 주세요.") Set<@NotNull BannerPlace> places,
    @NotNull(message = "시작하는 날을 골라 주세요.") LocalDate startsOn,
    @NotNull(message = "끝나는 날을 골라 주세요.") LocalDate endsOn) {
}
