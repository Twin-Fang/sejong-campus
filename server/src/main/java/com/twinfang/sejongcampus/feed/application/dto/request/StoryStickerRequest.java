package com.twinfang.sejongcampus.feed.application.dto.request;

import com.twinfang.sejongcampus.common.core.WebLink;
import com.twinfang.sejongcampus.feed.core.StickerType;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.Objects;
import java.util.UUID;

/**
 * x와 y는 스티커의 가운데이고 width, height와 함께 사진에 대한 비율이다. rotation은 시계 방향의 각도다. style은 화면이 정하는 모양의 번호다.
 * memberId는 언급, url은 링크, options는 설문, emoji는 공감과 이모지 막대에만 쓴다. text는 링크에 보일 글이거나 설문, 질문, 이모지 막대의 물음이다
 */
public record StoryStickerRequest(
    @NotNull StickerType type,
    @NotNull @DecimalMin("0") @DecimalMax("1") Double x,
    @NotNull @DecimalMin("0") @DecimalMax("1") Double y,
    @NotNull @DecimalMin("0.01") @DecimalMax("1") Double width,
    @NotNull @DecimalMin("0.01") @DecimalMax("1") Double height,
    @DecimalMin("-360") @DecimalMax("360") Double rotation,
    @Min(0) @Max(99) Integer style,
    UUID memberId,
    @NotNull @Size(max = 100, message = "스티커의 글은 100자까지 쓸 수 있어요.") String text,
    @Pattern(regexp = WebLink.PATTERN, message = WebLink.MESSAGE) @Size(max = 500, message = "주소는 500자까지 쓸 수 있어요.") String url,
    @Size(max = 50) String emoji,
    @NotNull List<@NotBlank(message = "보기를 모두 적어 주세요.") @Size(max = 30, message = "보기는 30자까지 쓸 수 있어요.") String> options) {

  // 종류에 쓰지 않는 값은 버린다
  public StoryStickerRequest {
    rotation = Objects.requireNonNullElse(rotation, 0.0);
    style = Objects.requireNonNullElse(style, 0);
    memberId = type == StickerType.MENTION ? memberId : null;
    url = type == StickerType.LINK ? WebLink.blankToNull(url) : null;
    emoji = type == StickerType.REACTION || type == StickerType.SLIDER ? emoji : null;
    options = type == StickerType.POLL && options != null ? options.stream().map(option -> Objects.requireNonNullElse(option, "").strip()).toList() : List.of();
    text = text == null || type == StickerType.MENTION || type == StickerType.REACTION ? "" : text.strip();
    if (text.isEmpty() && url != null && url.matches(WebLink.PATTERN)) {
      text = url.split("[/:?#]")[3];
    }
  }
}
