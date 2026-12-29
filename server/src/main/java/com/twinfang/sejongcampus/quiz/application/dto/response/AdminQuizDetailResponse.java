package com.twinfang.sejongcampus.quiz.application.dto.response;

import com.twinfang.sejongcampus.quiz.core.QuizQuestion;
import java.util.List;

public record AdminQuizDetailResponse(AdminQuizResponse quiz, List<QuizQuestion> questions, List<AdminQuizReportResponse> reports) {
}
