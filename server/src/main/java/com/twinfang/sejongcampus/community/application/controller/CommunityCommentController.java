package com.twinfang.sejongcampus.community.application.controller;

import com.twinfang.sejongcampus.community.application.dto.request.CommentCreateRequest;
import com.twinfang.sejongcampus.community.application.dto.request.CommentUpdateRequest;
import com.twinfang.sejongcampus.community.application.dto.response.CommentResponse;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.community.application.dto.response.MyCommentResponse;
import com.twinfang.sejongcampus.community.application.service.CommunityCommentService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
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

@RestController
@RequestMapping("/api/community")
@RequiredArgsConstructor
public class CommunityCommentController {

  private final CommunityCommentService commentService;

  @GetMapping("/posts/{postId}/comments")
  public List<CommentResponse> getComments(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID postId) {
    return commentService.getComments(postId, memberId(jwt));
  }

  @PostMapping("/posts/{postId}/comments")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID postId,
      @Valid @RequestBody CommentCreateRequest request) {
    return new CreatedResponse(commentService.create(postId, memberId(jwt), request));
  }

  @GetMapping("/comments/mine")
  public PagedModel<MyCommentResponse> getMyComments(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(commentService.getMyComments(memberId(jwt), page, size));
  }

  @PutMapping("/comments/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody CommentUpdateRequest request) {
    commentService.update(id, memberId(jwt), request);
  }

  @DeleteMapping("/comments/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    commentService.delete(id, memberId(jwt));
  }

  @PutMapping("/comments/{id}/like")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void like(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    commentService.like(id, memberId(jwt));
  }

  @DeleteMapping("/comments/{id}/like")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unlike(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    commentService.unlike(id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
