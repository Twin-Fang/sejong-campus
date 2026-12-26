package com.twinfang.sejongcampus.shop.application.dto.request;

import jakarta.validation.constraints.NotNull;
import java.util.UUID;

/** intoId는 남길 가게다 */
public record ShopMergeRequest(@NotNull UUID intoId) {
}
