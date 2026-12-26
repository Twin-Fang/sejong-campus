package com.twinfang.sejongcampus.chat.application.dto.response;

import java.util.UUID;

/** 채팅방에 보낸 미니게임. number가 null이면 방을, 아니면 그 번째 결과를 보낸 것이다. game은 LUNCH, LADDER, WHEEL 가운데 하나다 */
public record ChatGameResponse(UUID roomId, String game, String name, Integer number, String title, String detail) {
}
