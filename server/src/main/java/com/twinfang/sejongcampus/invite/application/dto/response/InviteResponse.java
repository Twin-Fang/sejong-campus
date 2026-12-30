package com.twinfang.sejongcampus.invite.application.dto.response;

// 가입한 친구가 누구인지는 알리지 않는다. 회수한 초대는 friends와 received에서 뺀다. 금액이 0이면 지금은 주지 않는다
public record InviteResponse(String code, String path, long friends, long received, int inviterAmount, int inviteeAmount) {
}
