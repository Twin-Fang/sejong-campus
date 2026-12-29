package com.twinfang.sejongcampus.quiz.application.dto.response;

import java.util.UUID;

/** 맞힌 수와 걸린 시간의 합이 모두 같으면 rank도 같다. rankChange는 앞 문제보다 오른 계단이고 내려갔으면 음수다. nameDetail은 실명이 같은 사람을 구분할 때만 있다. id는 회원이 아니라 이 방의 참여자 id다 */
public record QuizRankResponse(int rank, int rankChange, UUID id, String name, String nameDetail, boolean mine, int correctCount, long timeMillis) {
}
