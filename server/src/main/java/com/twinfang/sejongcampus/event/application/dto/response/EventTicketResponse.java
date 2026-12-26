package com.twinfang.sejongcampus.event.application.dto.response;

import java.time.Instant;

/** 현장에서 보여 줄 QR. 화면은 expiresAt 전에 새로 받는다 */
public record EventTicketResponse(Instant serverTime, String code, Instant expiresAt, String name, String department) {
}
