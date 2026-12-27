package com.twinfang.sejongcampus.game.application.dto.response;

import com.twinfang.sejongcampus.game.core.GameType;

/** enabled가 거짓이면 잠시 쉬는 게임이다. capacity는 같이 하는 방에 들어올 수 있는 사람 수다 */
public record GameStatusResponse(GameType game, boolean enabled, int capacity) {
}
