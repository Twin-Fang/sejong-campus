package com.twinfang.sejongcampus.shop.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.util.UUID;

/**
 * 제휴 하나. 새로 올릴 때 shopId, newShop, name 가운데 하나만 준다. name은 학교 주변 매장이 아닌 제휴(공연, 어학 등)의 이름이다.
 * 고칠 때는 매장을 바꾸지 않는다. areaId를 주면 매장의 구역을 바꾼다
 */
public record ShopDealRequest(
    UUID shopId,
    @Valid NewShopRequest newShop,
    @Size(max = 60, message = "이름은 60자까지 쓸 수 있어요.") String name,
    UUID areaId,
    @NotBlank(message = "제휴 내용을 적어 주세요.") @Size(max = 40, message = "제휴 내용은 40자까지 쓸 수 있어요.") String benefit,
    @Size(max = 100, message = "조건은 100자까지 쓸 수 있어요.") String terms,
    LocalDate endsOn,
    UUID photoId) {
}
