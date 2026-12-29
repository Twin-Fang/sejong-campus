package com.twinfang.sejongcampus.quiz.application.dto.response;

/** 신고된 퀴즈나 방. 둘 가운데 하나만 있다 */
public record ReportedQuizResponse(AdminQuizDetailResponse quiz, AdminQuizRoomDetailResponse room) {
}
