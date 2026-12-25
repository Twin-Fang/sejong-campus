package com.twinfang.sejongcampus.todo.application.dto.request;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** tone은 앱과 웹이 함께 쓰는 색 번호다 */
public record TodoCategoryRequest(
    @NotBlank(message = "분류 이름을 적어 주세요.") @Size(max = 20, message = "분류 이름은 20자까지 적을 수 있어요.") String name,
    @NotNull(message = "색을 골라 주세요.") @Min(value = 0, message = "색을 다시 골라 주세요.") @Max(value = 4, message = "색을 다시 골라 주세요.") Integer tone,
    @NotNull(message = "친구에게 보여 줄지 골라 주세요.") Boolean friendsVisible) {
}
