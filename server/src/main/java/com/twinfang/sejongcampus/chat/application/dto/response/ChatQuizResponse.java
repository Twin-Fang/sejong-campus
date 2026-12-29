package com.twinfang.sejongcampus.chat.application.dto.response;

import java.util.UUID;

/** 채팅방에 보낸 퀴즈 방. round가 null이면 방을, 아니면 그 차례의 결과를 보낸 것이다. 결과면 title은 1위, detail은 2위와 3위다 */
public record ChatQuizResponse(UUID roomId, String name, int questionCount, boolean nicknameAllowed, Integer round, String title, String detail) {
}
