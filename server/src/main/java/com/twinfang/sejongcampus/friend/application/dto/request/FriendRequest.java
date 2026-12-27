package com.twinfang.sejongcampus.friend.application.dto.request;

import jakarta.validation.constraints.NotNull;
import java.util.UUID;

public record FriendRequest(@NotNull UUID memberId) {
}
