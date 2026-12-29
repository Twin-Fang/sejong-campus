package com.twinfang.sejongcampus.quiz.application.dto.request;

import com.twinfang.sejongcampus.community.core.ReportReason;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** aboutQuiz면 문제를, 아니면 방(방 이름과 사람들이 쓴 이름)을 신고한다 */
public record QuizReportRequest(
    @NotNull Boolean aboutQuiz,
    @NotNull(message = "신고하는 이유를 골라 주세요.") ReportReason reason,
    @Size(max = 200, message = "자세한 내용은 200자까지 쓸 수 있어요.") String detail) {
}
