package com.twinfang.sejongcampus.community.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record CommentUpdateRequest(
    @NotBlank(message = "댓글을 적어 주세요.") @Size(max = 1000, message = "댓글은 1,000자까지 쓸 수 있어요.") String content) {

}
