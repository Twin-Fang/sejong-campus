package com.twinfang.sejongcampus.shop.application.dto.request;

import com.twinfang.sejongcampus.shop.core.ShopKind;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/** 카카오맵에서 고른 장소. query는 검색창에 직접 친 검색어다. 카카오가 준 이름, 주소, 좌표, 분류는 받지 않고, kind와 areaId는 사람이 고른다 */
public record PlaceRequest(
    @NotNull(message = "가게를 골라 주세요.") @Pattern(regexp = "[1-9][0-9]{0,14}", message = "가게를 다시 골라 주세요.") String placeId,
    @NotBlank(message = "가게를 검색해서 골라 주세요.") @Size(max = 60, message = "검색어는 60자까지 쓸 수 있어요.") String query,
    @NotNull(message = "가게의 종류를 골라 주세요.") ShopKind kind,
    UUID areaId) {
}
