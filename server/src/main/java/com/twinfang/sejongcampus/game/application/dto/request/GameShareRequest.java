package com.twinfang.sejongcampus.game.application.dto.request;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import java.util.UUID;

/** number가 있으면 그 번째 결과를, 없으면 방을 보낸다. clientMessageId는 채팅 메시지와 같고 다시 보낼 때는 같은 값을 쓴다 */
public record GameShareRequest(@NotNull UUID chatRoomId, @NotNull UUID clientMessageId, @Min(1) Integer number) {
}
