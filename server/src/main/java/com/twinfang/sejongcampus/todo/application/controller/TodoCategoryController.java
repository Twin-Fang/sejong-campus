package com.twinfang.sejongcampus.todo.application.controller;

import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.todo.application.dto.request.TodoCategoryOrderRequest;
import com.twinfang.sejongcampus.todo.application.dto.request.TodoCategoryRequest;
import com.twinfang.sejongcampus.todo.application.dto.request.TodoSettingRequest;
import com.twinfang.sejongcampus.todo.application.dto.response.TodoSettingResponse;
import com.twinfang.sejongcampus.todo.application.service.TodoCategoryService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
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
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/todos")
@RequiredArgsConstructor
public class TodoCategoryController {

  private final TodoCategoryService categoryService;

  /** 분류 화면에 보이는 것을 모두 준다 */
  @GetMapping("/settings")
  public TodoSettingResponse getSetting(@AuthenticationPrincipal Jwt jwt) {
    return categoryService.getSetting(memberId(jwt));
  }

  @PutMapping("/settings")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void updateSetting(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody TodoSettingRequest request) {
    categoryService.updateSetting(memberId(jwt), request.showDeadlines());
  }

  @PostMapping("/categories")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody TodoCategoryRequest request) {
    return new CreatedResponse(categoryService.create(memberId(jwt), request));
  }

  @PutMapping("/categories/order")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void reorder(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody TodoCategoryOrderRequest request) {
    categoryService.reorder(memberId(jwt), request.categoryIds());
  }

  @PutMapping("/categories/{categoryId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID categoryId, @Valid @RequestBody TodoCategoryRequest request) {
    categoryService.update(memberId(jwt), categoryId, request);
  }

  @DeleteMapping("/categories/{categoryId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID categoryId) {
    categoryService.delete(memberId(jwt), categoryId);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
