package com.twinfang.sejongcampus.feed.application.controller;

import com.twinfang.sejongcampus.community.application.dto.request.CommentUpdateRequest;
import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.feed.application.dto.request.FeedCommentCreateRequest;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedCommentResponse;
import com.twinfang.sejongcampus.feed.application.service.FeedCommentService;
import com.twinfang.sejongcampus.feed.application.service.FeedModerationService;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import jakarta.validation.Valid;
import java.util.List;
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
@RequestMapping("/api/feed")
@RequiredArgsConstructor
public class FeedCommentController {

  private final FeedCommentService commentService;
  private final FeedModerationService moderationService;

  @GetMapping("/posts/{postId}/comments")
  public List<FeedCommentResponse> getComments(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID postId) {
    return commentService.getComments(postId, memberId(jwt));
  }

  @PostMapping("/posts/{postId}/comments")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID postId, @Valid @RequestBody FeedCommentCreateRequest request) {
    return new CreatedResponse(commentService.create(postId, memberId(jwt), request));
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

  @PutMapping("/comments/{id}/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ReportRequest request) {
    moderationService.report(FeedTarget.FEED_COMMENT, id, memberId(jwt), request);
  }

  @PutMapping("/comments/{id}/block")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void blockAuthor(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    moderationService.blockAuthor(FeedTarget.FEED_COMMENT, id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
