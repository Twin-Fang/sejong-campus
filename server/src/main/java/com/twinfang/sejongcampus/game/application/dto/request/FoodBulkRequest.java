package com.twinfang.sejongcampus.game.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

public record FoodBulkRequest(@NotEmpty @Size(max = 200, message = "한 번에 200개까지 넣을 수 있어요.") List<@NotNull @Valid FoodRequest> foods) {
}
