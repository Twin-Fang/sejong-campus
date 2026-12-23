package com.twinfang.sejongcampus.market.application.dto.request;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.market.core.BookCondition;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

// title은 책 제목이다. authorDisplay는 올릴 때만 쓴다
public record MarketItemRequest(
    @NotBlank(message = "책 제목을 적어 주세요.") @Size(max = 100, message = "책 제목은 100자까지 쓸 수 있어요.") String title,
    @NotNull @Size(max = 50, message = "과목은 50자까지 쓸 수 있어요.") String course,
    @NotNull(message = "가격을 적어 주세요.") @Min(value = 0, message = "가격을 다시 확인해 주세요.")
    @Max(value = 1_000_000, message = "가격은 100만 원까지 적을 수 있어요.") Integer price,
    @NotNull(message = "책 상태를 골라 주세요.") BookCondition condition,
    @NotBlank(message = "만날 곳을 적어 주세요.") @Size(max = 50, message = "만날 곳은 50자까지 쓸 수 있어요.") String place,
    @NotBlank(message = "설명을 적어 주세요.") @Size(max = 2000, message = "설명은 2,000자까지 쓸 수 있어요.") String content,
    @NotNull List<@NotNull UUID> imageIds,
    AuthorDisplay authorDisplay) {
}
