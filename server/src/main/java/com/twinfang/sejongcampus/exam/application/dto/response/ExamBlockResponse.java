package com.twinfang.sejongcampus.exam.application.dto.response;

import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamReuploadRepository.Block;

// source는 같은 족보다. 구매 기록이 지워져 찾지 못하면 null이다
public record ExamBlockResponse(Block block, AdminExamResponse source) {
}
