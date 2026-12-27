package com.twinfang.sejongcampus.friend.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** 학번 전체나 이름 전체 */
public record FriendSearchRequest(
    @NotBlank(message = "학번이나 이름을 입력해 주세요.") @Size(max = 100, message = "학번이나 이름을 다시 확인해 주세요.") String keyword) {
}
