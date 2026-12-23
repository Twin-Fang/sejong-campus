package com.twinfang.sejongcampus.community.application.dto.request;

import com.twinfang.sejongcampus.community.core.ReportReason;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record ReportRequest(
    @NotNull(message = "신고하는 이유를 골라 주세요.") ReportReason reason,
    @Size(max = 200, message = "자세한 내용은 200자까지 쓸 수 있어요.") String detail) {
}
