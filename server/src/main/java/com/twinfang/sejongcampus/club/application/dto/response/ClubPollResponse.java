package com.twinfang.sejongcampus.club.application.dto.response;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * 투표. resultVisible은 내가 골랐거나, 마감됐거나, 운영진이면 참이다. total은 지금 부원과 운영진의 수, answered는 답한 사람 수다.
 * remindedOn은 운영진에게만, people은 운영진이 하나를 열 때만 준다. 익명이어도 누가 답했는지는 people에 있다
 */
public record ClubPollResponse(UUID id, String question, boolean multiple, boolean anonymous, Instant closesAt, boolean closed, Instant createdAt,
    int total, int answered, boolean resultVisible, List<Option> options, LocalDate remindedOn, People people) {

  /** count는 resultVisible이 거짓이면 null이다. voters는 하나를 열 때만 있고, 익명이거나 resultVisible이 거짓이면 null이다 */
  public record Option(UUID id, String content, boolean mine, Integer count, List<ClubPersonResponse> voters) {
  }

  public record People(List<ClubPersonResponse> answered, List<ClubPersonResponse> unanswered) {
  }
}
