package com.twinfang.sejongcampus.community.application.dto.request;

import com.twinfang.sejongcampus.community.core.BoardSpace;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

// space와 topic은 비울 수 있다. 고칠 때 비우면 있던 값을 그대로 둔다
public record BoardRequest(
    @NotBlank(message = "게시판 이름을 적어 주세요.") @Size(max = 20, message = "이름은 20자까지 쓸 수 있어요.") String name,
    @NotNull @Size(max = 100, message = "설명은 100자까지 쓸 수 있어요.") String description,
    BoardSpace space,
    @Size(max = 20, message = "주제는 20자까지 쓸 수 있어요.") String topic) {
}
