package com.twinfang.sejongcampus.todo.application.controller;

import com.twinfang.sejongcampus.todo.application.dto.response.FriendTodoDayResponse;
import com.twinfang.sejongcampus.todo.application.dto.response.TodoFriendResponse;
import com.twinfang.sejongcampus.todo.application.service.FriendTodoService;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat.ISO;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/todos")
@RequiredArgsConstructor
public class FriendTodoController {

  private final FriendTodoService friendTodoService;

  @GetMapping("/friends")
  public List<TodoFriendResponse> getFriends(@AuthenticationPrincipal Jwt jwt) {
    return friendTodoService.getFriends(memberId(jwt));
  }

  @GetMapping("/friends/{friendId}/days/{day}")
  public FriendTodoDayResponse getDay(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID friendId,
      @PathVariable @DateTimeFormat(iso = ISO.DATE) LocalDate day) {
    return friendTodoService.getDay(memberId(jwt), friendId, day);
  }

  @PutMapping("/{todoId}/days/{day}/cheer")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cheer(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID todoId,
      @PathVariable @DateTimeFormat(iso = ISO.DATE) LocalDate day) {
    friendTodoService.cheer(memberId(jwt), todoId, day);
  }

  @DeleteMapping("/{todoId}/days/{day}/cheer")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancelCheer(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID todoId,
      @PathVariable @DateTimeFormat(iso = ISO.DATE) LocalDate day) {
    friendTodoService.cancelCheer(memberId(jwt), todoId, day);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
