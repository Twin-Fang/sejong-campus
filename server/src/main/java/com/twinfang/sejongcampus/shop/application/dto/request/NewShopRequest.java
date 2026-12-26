package com.twinfang.sejongcampus.shop.application.dto.request;

import com.twinfang.sejongcampus.shop.core.ShopKind;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/** 목록에 없는 가게. 지도에서 찍은 위치는 받지 않는다 */
public record NewShopRequest(
    @NotBlank(message = "가게 이름을 적어 주세요.") @Size(max = 60, message = "가게 이름은 60자까지 쓸 수 있어요.") String name,
    @NotNull(message = "가게의 종류를 골라 주세요.") ShopKind kind,
    UUID areaId,
    @NotBlank(message = "가게가 있는 곳을 적어 주세요.") @Size(max = 120, message = "있는 곳은 120자까지 쓸 수 있어요.") String address) {
}
