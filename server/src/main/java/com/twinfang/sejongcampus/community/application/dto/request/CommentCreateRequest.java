package com.twinfang.sejongcampus.community.application.dto.request;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;

// parentId가 있으면 그 댓글의 답글이다
public record CommentCreateRequest(
    UUID parentId,
    @NotBlank(message = "댓글을 적어 주세요.") @Size(max = 1000, message = "댓글은 1,000자까지 쓸 수 있어요.") String content,
    @NotNull(message = "이름을 어떻게 보여 줄지 골라 주세요.") AuthorDisplay authorDisplay) {

}
