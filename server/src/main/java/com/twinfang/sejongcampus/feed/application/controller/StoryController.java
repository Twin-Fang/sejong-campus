package com.twinfang.sejongcampus.feed.application.controller;

import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.feed.application.dto.request.FeedShareRequest;
import com.twinfang.sejongcampus.feed.application.dto.request.QuestionAnswerRequest;
import com.twinfang.sejongcampus.feed.application.dto.request.StickerAnswerRequest;
import com.twinfang.sejongcampus.feed.application.dto.request.StoryCreateRequest;
import com.twinfang.sejongcampus.feed.application.dto.request.StoryReplyRequest;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedShareResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StickerAnswerResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryGroupResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryStickerResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryViewerResponse;
import com.twinfang.sejongcampus.feed.application.service.FeedModerationService;
import com.twinfang.sejongcampus.feed.application.service.FeedShareService;
import com.twinfang.sejongcampus.feed.application.service.StoryService;
import com.twinfang.sejongcampus.feed.application.service.StoryStickerService;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import jakarta.validation.Valid;
import java.util.List;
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
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/stories")
@RequiredArgsConstructor
public class StoryController {

  private final StoryService storyService;
  private final StoryStickerService stickerService;
  private final FeedShareService shareService;
  private final FeedModerationService moderationService;
  private final FileDownload fileDownload;

  @GetMapping
  public List<StoryGroupResponse> getStories(@AuthenticationPrincipal Jwt jwt) {
    return storyService.getStories(memberId(jwt));
  }

  @GetMapping("/members/{memberId}")
  public StoryGroupResponse getMemberStories(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID memberId) {
    return storyService.getMemberStories(memberId, memberId(jwt));
  }

  @GetMapping("/{id}/photos/{photoId}")
  public ResponseEntity<Resource> getPhoto(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID photoId) {
    return fileDownload.respondRechecked(storyService.getPhoto(id, photoId, memberId(jwt)));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody StoryCreateRequest request) {
    return new CreatedResponse(storyService.create(memberId(jwt), request));
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    storyService.delete(id, memberId(jwt));
  }

  @PutMapping("/{id}/view")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void view(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    storyService.view(id, memberId(jwt));
  }

  @PutMapping("/{id}/like")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void like(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    storyService.like(id, memberId(jwt));
  }

  @DeleteMapping("/{id}/like")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unlike(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    storyService.unlike(id, memberId(jwt));
  }

  @PostMapping("/{id}/share")
  public FeedShareResponse share(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody FeedShareRequest request) {
    return shareService.shareStory(id, memberId(jwt), request);
  }

  @GetMapping("/{id}/viewers")
  public List<StoryViewerResponse> getViewers(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return storyService.getViewers(id, memberId(jwt));
  }

  /** 돌려주는 id는 답장을 보낸 친구 채팅방이다 */
  @PostMapping("/{id}/reply")
  public CreatedResponse reply(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody StoryReplyRequest request) {
    return new CreatedResponse(storyService.reply(id, memberId(jwt), request));
  }

  @PutMapping("/{id}/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ReportRequest request) {
    moderationService.report(FeedTarget.STORY, id, memberId(jwt), request);
  }

  @PutMapping("/{id}/block")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void blockAuthor(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    moderationService.blockAuthor(FeedTarget.STORY, id, memberId(jwt));
  }

  /** 설문, 공감, 이모지 막대에 답한다. 답한 뒤의 스티커를 돌려준다 */
  @PutMapping("/{id}/stickers/{stickerId}/answer")
  public StoryStickerResponse vote(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID stickerId,
      @Valid @RequestBody StickerAnswerRequest request) {
    return stickerService.vote(id, stickerId, memberId(jwt), request.value());
  }

  @DeleteMapping("/{id}/stickers/{stickerId}/answer")
  public StoryStickerResponse cancelReaction(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID stickerId) {
    return stickerService.cancelReaction(id, stickerId, memberId(jwt));
  }

  /** 질문에 글로 답한다 */
  @PostMapping("/{id}/stickers/{stickerId}/answers")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void writeAnswer(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID stickerId,
      @Valid @RequestBody QuestionAnswerRequest request) {
    stickerService.write(id, stickerId, memberId(jwt), request.content());
  }

  /** 스토리를 올린 학생만 본다 */
  @GetMapping("/{id}/stickers/{stickerId}/answers")
  public List<StickerAnswerResponse> getAnswers(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID stickerId) {
    return stickerService.getAnswers(id, stickerId, memberId(jwt));
  }

  /** 언급된 내 이름을 뺀다 */
  @DeleteMapping("/{id}/stickers/{stickerId}/mention")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void removeMention(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID stickerId) {
    stickerService.removeMention(id, stickerId, memberId(jwt));
  }

  @DeleteMapping("/answers/{answerId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deleteAnswer(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID answerId) {
    stickerService.deleteAnswer(answerId, memberId(jwt));
  }

  @PutMapping("/answers/{answerId}/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void reportAnswer(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID answerId, @Valid @RequestBody ReportRequest request) {
    moderationService.report(FeedTarget.STORY_ANSWER, answerId, memberId(jwt), request);
  }

  @PutMapping("/answers/{answerId}/block")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void blockAnswerer(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID answerId) {
    moderationService.blockAuthor(FeedTarget.STORY_ANSWER, answerId, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
