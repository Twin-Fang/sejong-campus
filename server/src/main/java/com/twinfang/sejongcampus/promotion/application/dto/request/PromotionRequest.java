package com.twinfang.sejongcampus.promotion.application.dto.request;

import com.twinfang.sejongcampus.promotion.core.PrizeDelivery;
import com.twinfang.sejongcampus.promotion.core.PromotionCondition;
import com.twinfang.sejongcampus.promotion.core.PromotionKind;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** announceAt은 추첨에만 있다. 고칠 때 kind는 바꿀 수 없다 */
public record PromotionRequest(
    @NotNull PromotionKind kind,
    @NotBlank(message = "이름을 적어 주세요.") @Size(max = 40, message = "이름은 40자까지 적을 수 있어요.") String title,
    @NotNull @Size(max = 300, message = "설명은 300자까지 적을 수 있어요.") String description,
    @NotNull PromotionCondition condition,
    @NotNull(message = "시작하는 때를 골라 주세요.") Instant startsAt,
    @NotNull(message = "끝나는 때를 골라 주세요.") Instant endsAt,
    Instant announceAt,
    @NotNull(message = "경품을 받는 기한을 골라 주세요.") Instant claimBy,
    @NotEmpty(message = "경품을 하나 이상 적어 주세요.") @Size(max = 10, message = "경품은 10가지까지 적을 수 있어요.") List<@NotNull @Valid PrizeRequest> prizes) {

  /** 이미 있는 경품을 고칠 때만 id가 있다 */
  public record PrizeRequest(
      UUID id,
      @NotBlank(message = "경품 이름을 적어 주세요.") @Size(max = 40, message = "경품 이름은 40자까지 적을 수 있어요.") String name,
      @Min(value = 1, message = "인원은 1명 이상이어야 해요.") @Max(value = 1000, message = "인원은 1,000명까지 적을 수 있어요.") int quantity,
      @Min(value = 0, message = "한 개 값을 다시 확인해 주세요.") @Max(value = 100_000_000, message = "한 개 값을 다시 확인해 주세요.") int price,
      @NotNull PrizeDelivery delivery,
      @Size(max = 100, message = "쓸 수 있는 곳은 100자까지 적을 수 있어요.") String usePlace,
      LocalDate useUntil) {
  }
}
