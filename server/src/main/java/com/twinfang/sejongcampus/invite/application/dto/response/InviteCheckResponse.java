package com.twinfang.sejongcampus.invite.application.dto.response;

// amount는 처음 가입하면 받는 크레딧이고, 0이면 지금은 주지 않는다
public record InviteCheckResponse(boolean valid, int amount) {
}
