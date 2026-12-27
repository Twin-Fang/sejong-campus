package com.twinfang.sejongcampus.groupchat.application.dto.request;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

public record TeamInviteRequest(@NotEmpty @Size(max = 49, message = "팀 채팅방에는 50명까지 들어올 수 있어요.") List<@NotNull UUID> memberIds) {
}
