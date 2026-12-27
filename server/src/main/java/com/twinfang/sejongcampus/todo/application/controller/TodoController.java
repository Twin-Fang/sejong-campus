package com.twinfang.sejongcampus.todo.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.todo.application.dto.request.TodoRequest;
import com.twinfang.sejongcampus.todo.application.dto.response.TodoCountResponse;
import com.twinfang.sejongcampus.todo.application.dto.response.TodoDayResponse;
import com.twinfang.sejongcampus.todo.application.service.TodoService;
import com.twinfang.sejongcampus.todo.core.DeleteScope;
import jakarta.validation.Valid;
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
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 반복하는 할 일은 id 하나가 여러 날에 있어, 어느 날의 것인지 주소의 day로 받는다 */
@RestController
@RequestMapping("/api/todos")
@RequiredArgsConstructor
public class TodoController {

  private final TodoService todoService;

  @GetMapping("/days/{day}")
  public TodoDayResponse getDay(@AuthenticationPrincipal Jwt jwt, @PathVariable @DateTimeFormat(iso = ISO.DATE) LocalDate day) {
    return todoService.getDay(memberId(jwt), day);
  }

  @GetMapping("/days")
  public List<TodoCountResponse> countDays(@AuthenticationPrincipal Jwt jwt, @RequestParam @DateTimeFormat(iso = ISO.DATE) LocalDate from,
      @RequestParam @DateTimeFormat(iso = ISO.DATE) LocalDate to) {
    return todoService.countDays(memberId(jwt), from, to);
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody TodoRequest request) {
    return new CreatedResponse(todoService.create(memberId(jwt), request));
  }

  /** 반복을 중간에 고치면 새 id가 생긴다 */
  @PutMapping("/{todoId}/days/{day}")
  public CreatedResponse update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID todoId,
      @PathVariable @DateTimeFormat(iso = ISO.DATE) LocalDate day, @Valid @RequestBody TodoRequest request) {
    return new CreatedResponse(todoService.update(memberId(jwt), todoId, day, request));
  }

  @DeleteMapping("/{todoId}/days/{day}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID todoId,
      @PathVariable @DateTimeFormat(iso = ISO.DATE) LocalDate day, @RequestParam(defaultValue = "DAY") DeleteScope scope) {
    todoService.delete(memberId(jwt), todoId, day, scope);
  }

  @PutMapping("/{todoId}/days/{day}/done")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void complete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID todoId,
      @PathVariable @DateTimeFormat(iso = ISO.DATE) LocalDate day) {
    todoService.complete(memberId(jwt), todoId, day);
  }

  @DeleteMapping("/{todoId}/days/{day}/done")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void reopen(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID todoId,
      @PathVariable @DateTimeFormat(iso = ISO.DATE) LocalDate day) {
    todoService.reopen(memberId(jwt), todoId, day);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
