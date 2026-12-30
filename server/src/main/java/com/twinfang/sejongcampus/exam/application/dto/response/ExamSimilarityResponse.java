package com.twinfang.sejongcampus.exam.application.dto.response;

import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamReuploadRepository.Similarity;

// source는 다른 학생이 먼저 올린 족보다
public record ExamSimilarityResponse(Similarity similarity, AdminExamResponse material, AdminExamResponse source) {
}
