package com.twinfang.sejongcampus.todo.application.dto.request;

import jakarta.validation.constraints.NotNull;
import java.util.List;
import java.util.UUID;

/** 내 분류 전체를 보일 순서대로 */
public record TodoCategoryOrderRequest(@NotNull(message = "순서를 다시 정해 주세요.") List<UUID> categoryIds) {
}
