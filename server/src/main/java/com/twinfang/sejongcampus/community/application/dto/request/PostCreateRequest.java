package com.twinfang.sejongcampus.community.application.dto.request;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

// fileIds는 먼저 올린 파일이고 없으면 null이다
public record PostCreateRequest(
    @NotNull(message = "게시판을 골라 주세요.") UUID boardId,
    @NotBlank(message = "제목을 적어 주세요.") @Size(max = 100, message = "제목은 100자까지 쓸 수 있어요.") String title,
    @NotBlank(message = "내용을 적어 주세요.") @Size(max = 10000, message = "내용은 10,000자까지 쓸 수 있어요.") String content,
    @NotNull(message = "이름을 어떻게 보여 줄지 골라 주세요.") AuthorDisplay authorDisplay,
    @Size(max = 5, message = "파일은 5개까지 붙일 수 있어요.") List<UUID> fileIds) {

}
