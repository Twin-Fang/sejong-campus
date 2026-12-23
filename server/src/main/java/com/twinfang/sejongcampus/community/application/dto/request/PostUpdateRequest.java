package com.twinfang.sejongcampus.community.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

// 이미 본 학생이 있어 작성자 표시는 고칠 수 없다. fileIds가 null이면 붙인 파일을 그대로 둔다
public record PostUpdateRequest(
    @NotNull(message = "게시판을 골라 주세요.") UUID boardId,
    @NotBlank(message = "제목을 적어 주세요.") @Size(max = 100, message = "제목은 100자까지 쓸 수 있어요.") String title,
    @NotBlank(message = "내용을 적어 주세요.") @Size(max = 10000, message = "내용은 10,000자까지 쓸 수 있어요.") String content,
    @Size(max = 5, message = "파일은 5개까지 붙일 수 있어요.") List<UUID> fileIds) {

}
