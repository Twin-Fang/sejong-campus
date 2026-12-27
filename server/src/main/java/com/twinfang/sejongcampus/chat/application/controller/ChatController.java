package com.twinfang.sejongcampus.chat.application.controller;

import com.twinfang.sejongcampus.chat.application.dto.request.ChatMessageRequest;
import com.twinfang.sejongcampus.chat.application.dto.request.ChatMutedRequest;
import com.twinfang.sejongcampus.chat.application.dto.request.ChatReactionRequest;
import com.twinfang.sejongcampus.chat.application.dto.request.ChatReadRequest;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessageResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessagesResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatReactorResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatRoomDetailResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatRoomResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatUnreadCountResponse;
import com.twinfang.sejongcampus.chat.application.service.ChatActivity;
import com.twinfang.sejongcampus.chat.application.service.ChatMessageService;
import com.twinfang.sejongcampus.chat.application.service.ChatPinService;
import com.twinfang.sejongcampus.chat.application.service.ChatReactionService;
import com.twinfang.sejongcampus.chat.application.service.ChatRoomService;
import com.twinfang.sejongcampus.chat.core.ChatDomain;
import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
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
@RequestMapping("/api/chat/rooms")
@RequiredArgsConstructor
public class ChatController {

  private final ChatRoomService roomService;
  private final ChatMessageService messageService;
  private final ChatPinService pinService;
  private final ChatReactionService reactionService;
  private final ChatActivity chatActivity;
  private final FileDownload fileDownload;

  /** domain이 없으면 모든 서비스의 방을 준다 */
  @GetMapping
  public PagedModel<ChatRoomResponse> getRooms(@AuthenticationPrincipal Jwt jwt,
      @RequestParam(required = false) ChatDomain domain,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(roomService.getRooms(memberId(jwt), domain, page, size));
  }

  @GetMapping("/unread-count")
  public ChatUnreadCountResponse countUnread(@AuthenticationPrincipal Jwt jwt) {
    return new ChatUnreadCountResponse(roomService.countUnread(memberId(jwt)));
  }

  @GetMapping("/{roomId}")
  public ChatRoomDetailResponse getRoom(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId) {
    return roomService.getRoom(roomId, memberId(jwt));
  }

  @DeleteMapping("/{roomId}/participants/me")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void leave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId) {
    roomService.leave(roomId, memberId(jwt));
  }

  @PutMapping("/{roomId}/participants/{participantId}/block")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void block(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId, @PathVariable UUID participantId) {
    roomService.block(roomId, memberId(jwt), participantId);
  }

  @GetMapping("/{roomId}/messages")
  public ChatMessagesResponse getMessages(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId,
      @RequestParam(required = false) Long beforeSeq,
      @RequestParam(required = false) Long afterSeq,
      @RequestParam(defaultValue = "50") @Min(1) @Max(100) int size) {
    return messageService.getMessages(roomId, memberId(jwt), beforeSeq, afterSeq, size);
  }

  // Redis를 기다리는 동안 DB 연결을 잡지 않게 도배 확인을 먼저 한다
  @PostMapping("/{roomId}/messages")
  @ResponseStatus(HttpStatus.CREATED)
  public ChatMessageResponse send(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId,
      @Valid @RequestBody ChatMessageRequest request) {
    chatActivity.requireNotFlooding(memberId(jwt));
    return messageService.send(roomId, memberId(jwt), request);
  }

  @GetMapping("/{roomId}/messages/{messageId}/files/{fileId}/content")
  public ResponseEntity<Resource> getFile(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId, @PathVariable UUID messageId,
      @PathVariable UUID fileId) {
    return fileDownload.respond(messageService.getFile(roomId, memberId(jwt), messageId, fileId),
        CacheControl.maxAge(Duration.ofHours(1)).cachePrivate());
  }

  @PutMapping("/{roomId}/messages/{messageId}/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId, @PathVariable UUID messageId,
      @Valid @RequestBody ReportRequest request) {
    messageService.report(roomId, memberId(jwt), messageId, request);
  }

  /** 방에 하나뿐이라 다른 메시지를 고정하면 바뀐다 */
  @PutMapping("/{roomId}/messages/{messageId}/pin")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void pin(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId, @PathVariable UUID messageId) {
    chatActivity.requireNotFlooding(memberId(jwt));
    pinService.pin(roomId, memberId(jwt), messageId);
  }

  @DeleteMapping("/{roomId}/pin")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unpin(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId) {
    chatActivity.requireNotFlooding(memberId(jwt));
    pinService.unpin(roomId, memberId(jwt));
  }

  /** 한 사람이 하나만 한다. 다른 종류를 보내면 바뀌고, 같은 것을 다시 보내면 그대로다 */
  @PutMapping("/{roomId}/messages/{messageId}/reaction")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void react(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId, @PathVariable UUID messageId,
      @Valid @RequestBody ChatReactionRequest request) {
    chatActivity.requireNotFlooding(memberId(jwt));
    reactionService.react(roomId, memberId(jwt), messageId, request.type());
  }

  @DeleteMapping("/{roomId}/messages/{messageId}/reaction")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void cancelReaction(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId, @PathVariable UUID messageId) {
    chatActivity.requireNotFlooding(memberId(jwt));
    reactionService.cancel(roomId, memberId(jwt), messageId);
  }

  @GetMapping("/{roomId}/messages/{messageId}/reactions")
  public List<ChatReactorResponse> getReactors(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId, @PathVariable UUID messageId) {
    return reactionService.getReactors(roomId, memberId(jwt), messageId);
  }

  @PutMapping("/{roomId}/read")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void read(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId, @Valid @RequestBody ChatReadRequest request) {
    roomService.read(roomId, memberId(jwt), request.seq());
  }

  @PutMapping("/{roomId}/muted")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeMuted(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId, @Valid @RequestBody ChatMutedRequest request) {
    roomService.changeMuted(roomId, memberId(jwt), request.muted());
  }

  /** 방을 보고 있는 동안 20초마다 부르고, 방을 벗어나면 지운다. 보고 있으면 푸시를 보내지 않는다 */
  @PutMapping("/{roomId}/viewing")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void startViewing(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId) {
    roomService.requireParticipant(roomId, memberId(jwt));
    chatActivity.startViewing(roomId, memberId(jwt));
  }

  @DeleteMapping("/{roomId}/viewing")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void stopViewing(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID roomId) {
    chatActivity.stopViewing(roomId, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
