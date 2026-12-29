package com.twinfang.sejongcampus.quiz.application.dto.request;

/** 별명을 쓸 수 있는 방이면 방에서 쓸 이름을 적고, 실명 방이면 비운다 */
public record QuizJoinRequest(String nickname) {
}
