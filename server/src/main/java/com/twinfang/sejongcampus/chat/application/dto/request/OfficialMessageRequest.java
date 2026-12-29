package com.twinfang.sejongcampus.chat.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/** 관리자가 세종캠퍼스 이름으로 보내는 메시지. clientMessageId는 메시지마다 새로 만들고, 다시 보낼 때는 같은 값을 쓴다 */
public record OfficialMessageRequest(
    @NotNull UUID clientMessageId,
    @NotBlank(message = "메시지를 적어 주세요.") @Size(max = 1000, message = "메시지는 1,000자까지 쓸 수 있어요.") String content) {
}
