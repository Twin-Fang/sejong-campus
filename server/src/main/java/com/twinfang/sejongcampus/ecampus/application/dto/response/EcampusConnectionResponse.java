package com.twinfang.sejongcampus.ecampus.application.dto.response;

import java.time.Instant;

/**
 * passwordRequired면 학교가 저장한 비밀번호를 거절해 모으기를 멈춘 것이다. collecting이면 지금 모으는 중이다.
 * checkedAt은 마지막으로 다 모은 때이고, 연결하고 아직 한 번도 모으지 못했으면 null이다
 */
public record EcampusConnectionResponse(boolean connected, boolean passwordRequired, boolean collecting, Instant connectedAt, Instant checkedAt) {

  public static final EcampusConnectionResponse NONE = new EcampusConnectionResponse(false, false, false, null, null);
}
