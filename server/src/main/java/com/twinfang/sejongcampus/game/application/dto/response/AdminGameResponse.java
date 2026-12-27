package com.twinfang.sejongcampus.game.application.dto.response;

import com.twinfang.sejongcampus.game.core.GameType;

/** 오늘 연 방과 그 방의 참가자, 지금 열린 방의 수. 방을 지금 하는 게임으로 센다 */
public record AdminGameResponse(GameType game, boolean enabled, long todayRoomCount, long todayParticipantCount, long openRoomCount) {
}
