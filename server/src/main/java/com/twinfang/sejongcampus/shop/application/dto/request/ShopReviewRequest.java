package com.twinfang.sejongcampus.shop.application.dto.request;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.shop.core.ShopMood;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.Set;
import java.util.UUID;

/** shopId와 newShop 가운데 하나만 준다. 고칠 때는 가게와 이름 표시를 보지 않는다 */
public record ShopReviewRequest(
    UUID shopId,
    @Valid NewShopRequest newShop,
    @NotBlank(message = "한 줄로 알려 주세요.") @Size(max = 60, message = "한 줄 평은 60자까지 쓸 수 있어요.") String content,
    @Size(max = 20, message = "추천 메뉴는 20자까지 쓸 수 있어요.") String menu,
    @NotNull Set<ShopMood> moods,
    @NotNull List<UUID> photoIds,
    @NotNull(message = "이름을 어떻게 보일지 골라 주세요.") AuthorDisplay authorDisplay) {
}
