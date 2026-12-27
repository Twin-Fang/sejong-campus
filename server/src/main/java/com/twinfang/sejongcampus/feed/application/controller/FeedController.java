package com.twinfang.sejongcampus.feed.application.controller;

import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.feed.application.dto.request.FeedPostCreateRequest;
import com.twinfang.sejongcampus.feed.application.dto.request.FeedPostUpdateRequest;
import com.twinfang.sejongcampus.feed.application.dto.request.FeedShareRequest;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedPageResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedPostResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedProfileResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedShareResponse;
import com.twinfang.sejongcampus.feed.application.service.FeedModerationService;
import com.twinfang.sejongcampus.feed.application.service.FeedPostService;
import com.twinfang.sejongcampus.feed.application.service.FeedProfileService;
import com.twinfang.sejongcampus.feed.application.service.FeedShareService;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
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
@RequestMapping("/api/feed")
@RequiredArgsConstructor
public class FeedController {

  private final FeedPostService postService;
  private final FeedProfileService profileService;
  private final FeedShareService shareService;
  private final FeedModerationService moderationService;
  private final FileDownload fileDownload;

  @GetMapping("/posts")
  public FeedPageResponse getPosts(@AuthenticationPrincipal Jwt jwt, @RequestParam(required = false) String cursor,
      @RequestParam(defaultValue = "10") @Min(1) @Max(50) int size) {
    return postService.getPosts(memberId(jwt), cursor, size);
  }

  @GetMapping("/posts/saved")
  public FeedPageResponse getSavedPosts(@AuthenticationPrincipal Jwt jwt, @RequestParam(required = false) String cursor,
      @RequestParam(defaultValue = "30") @Min(1) @Max(50) int size) {
    return postService.getSavedPosts(memberId(jwt), cursor, size);
  }

  @GetMapping("/posts/{id}")
  public FeedPostResponse getPost(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return postService.getPost(id, memberId(jwt));
  }

  @GetMapping("/posts/{id}/photos/{photoId}")
  public ResponseEntity<Resource> getPhoto(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID photoId) {
    return fileDownload.respondRechecked(postService.getPhoto(id, photoId, memberId(jwt)));
  }

  @PostMapping("/posts")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody FeedPostCreateRequest request) {
    return new CreatedResponse(postService.create(memberId(jwt), request));
  }

  @PutMapping("/posts/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody FeedPostUpdateRequest request) {
    postService.update(id, memberId(jwt), request);
  }

  @DeleteMapping("/posts/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    postService.delete(id, memberId(jwt));
  }

  @PutMapping("/posts/{id}/like")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void like(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    postService.like(id, memberId(jwt));
  }

  @DeleteMapping("/posts/{id}/like")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unlike(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    postService.unlike(id, memberId(jwt));
  }

  @PutMapping("/posts/{id}/save")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void save(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    postService.save(id, memberId(jwt));
  }

  @DeleteMapping("/posts/{id}/save")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unsave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    postService.unsave(id, memberId(jwt));
  }

  @PostMapping("/posts/{id}/share")
  public FeedShareResponse share(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody FeedShareRequest request) {
    return shareService.sharePost(id, memberId(jwt), request);
  }

  @PutMapping("/posts/{id}/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ReportRequest request) {
    moderationService.report(FeedTarget.FEED_POST, id, memberId(jwt), request);
  }

  @PutMapping("/posts/{id}/block")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void blockAuthor(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    moderationService.blockAuthor(FeedTarget.FEED_POST, id, memberId(jwt));
  }

  @GetMapping("/members/{memberId}")
  public FeedProfileResponse getProfile(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID memberId) {
    return profileService.getProfile(memberId, memberId(jwt));
  }

  @GetMapping("/members/{memberId}/posts")
  public FeedPageResponse getMemberPosts(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID memberId, @RequestParam(required = false) String cursor,
      @RequestParam(defaultValue = "30") @Min(1) @Max(50) int size) {
    return postService.getMemberPosts(memberId, memberId(jwt), cursor, size);
  }

  @PutMapping("/members/{memberId}/block")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void blockMember(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID memberId) {
    moderationService.blockMember(memberId, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
