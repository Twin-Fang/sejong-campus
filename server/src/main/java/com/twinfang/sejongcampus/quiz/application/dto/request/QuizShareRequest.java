package com.twinfang.sejongcampus.quiz.application.dto.request;

import jakarta.validation.constraints.NotNull;
import java.util.UUID;

/** result면 마지막 순위를, 아니면 방을 보낸다. clientMessageId는 채팅 메시지와 같고 다시 보낼 때는 같은 값을 쓴다 */
public record QuizShareRequest(@NotNull UUID chatRoomId, @NotNull UUID clientMessageId, @NotNull Boolean result) {
}
