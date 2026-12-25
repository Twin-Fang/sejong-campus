package com.twinfang.sejongcampus.todo.application.dto.response;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** 친구가 공개한 분류만 담는다. 공개하지 않은 것이 있는지도 알리지 않는다 */
public record FriendTodoDayResponse(LocalDate date, List<Category> categories) {

  public record Category(UUID id, String name, int tone, List<Todo> todos) {
  }

  /** cheered는 내가 응원했는지다 */
  public record Todo(UUID id, String content, boolean done, boolean cheered) {
  }
}
