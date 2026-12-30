package com.twinfang.sejongcampus.exam.application.dto.response;

import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRefundRepository.RefundRequest;

// 관리자가 보는 환불 요청. reason은 화면에 보일 글이다
public record ExamRefundResponse(RefundRequest request, String reason, AdminExamResponse material) {
}
