package com.twinfang.sejongcampus.community.application.controller;

import com.twinfang.sejongcampus.community.application.dto.request.PostCreateRequest;
import com.twinfang.sejongcampus.community.application.dto.request.PostUpdateRequest;
import com.twinfang.sejongcampus.community.application.dto.response.BoardResponse;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.community.application.dto.response.PostDetailResponse;
import com.twinfang.sejongcampus.community.application.dto.response.PostSummaryResponse;
import com.twinfang.sejongcampus.community.application.service.CommunityPostService;
import com.twinfang.sejongcampus.community.core.BoardSpace;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Size;
import java.time.Duration;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.data.web.PagedModel;
import org.springframework.http.CacheControl;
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
@RequestMapping("/api/community")
@RequiredArgsConstructor
public class CommunityPostController {

  private final CommunityPostService postService;
  private final MemberService memberService;
  private final FileDownload fileDownload;

  @PutMapping("/consent")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void consent(@AuthenticationPrincipal Jwt jwt) {
    memberService.consentCommunity(memberId(jwt));
  }

  @GetMapping("/boards")
  public List<BoardResponse> getBoards(@AuthenticationPrincipal Jwt jwt) {
    return postService.getBoards(memberId(jwt));
  }

  @GetMapping("/posts")
  public PagedModel<PostSummaryResponse> getPosts(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(required = false) BoardSpace space,
      @RequestParam(required = false) UUID boardId,
      @RequestParam(required = false) @Size(max = 100) String query,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(postService.getPosts(space, boardId, query, memberId(jwt), page, size));
  }

  // 글자로는 맞지 않지만 뜻이 비슷한 글을 가까운 순서로 준다. 입력을 멈춘 뒤에 부른다
  @GetMapping("/posts/similar")
  public List<PostSummaryResponse> getSimilar(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(required = false) BoardSpace space,
      @RequestParam(required = false) UUID boardId,
      @RequestParam @Size(max = 100) String query) {
    return postService.getSimilar(space, boardId, query, memberId(jwt));
  }

  @GetMapping("/posts/popular")
  public List<PostSummaryResponse> getPopular(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(required = false) BoardSpace space,
      @RequestParam(required = false) UUID excludeId) {
    return postService.getPopular(space, excludeId, memberId(jwt));
  }

  @GetMapping("/posts/mine")
  public PagedModel<PostSummaryResponse> getMyPosts(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(postService.getMyPosts(memberId(jwt), page, size));
  }

  @GetMapping("/posts/scraps")
  public PagedModel<PostSummaryResponse> getScraps(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(postService.getScraps(memberId(jwt), page, size));
  }

  @GetMapping("/posts/{id}")
  public PostDetailResponse getPost(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return postService.getPost(id, memberId(jwt));
  }

  @GetMapping("/posts/{id}/files/{fileId}/content")
  public ResponseEntity<Resource> getFile(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID fileId) {
    return fileDownload.respond(postService.getFile(id, fileId, memberId(jwt)), CacheControl.maxAge(Duration.ofHours(1)).cachePrivate());
  }

  @PostMapping("/posts")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody PostCreateRequest request) {
    return new CreatedResponse(postService.createGeneral(memberId(jwt), request));
  }

  @PutMapping("/posts/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody PostUpdateRequest request) {
    postService.updateGeneral(id, memberId(jwt), request);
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

  @PutMapping("/posts/{id}/scrap")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void scrap(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    postService.scrap(id, memberId(jwt));
  }

  @DeleteMapping("/posts/{id}/scrap")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unscrap(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    postService.unscrap(id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
