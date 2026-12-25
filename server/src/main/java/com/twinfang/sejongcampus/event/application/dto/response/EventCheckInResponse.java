package com.twinfang.sejongcampus.event.application.dto.response;

/** alreadyReceived이면 전에 받은 사람이고 person.receivedAt이 그때다 */
public record EventCheckInResponse(boolean alreadyReceived, EventPersonResponse person, int received, int capacity) {
}
