package com.twinfang.sejongcampus.chat.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatMessagesResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatRoomDetailResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatRoomResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminMemberChatResponse;
import com.twinfang.sejongcampus.chat.application.service.AdminChatService;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.data.web.PagedModel;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/chat")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.CHAT_VIEW)
public class AdminChatController {

  private final AdminChatService chatService;
  private final AdminAuthService adminAuthService;
  private final FileDownload fileDownload;

  @GetMapping("/rooms")
  public PagedModel<AdminChatRoomResponse> search(@RequestParam(defaultValue = "") String query,
      @RequestParam(required = false) ChatRoomKind kind,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(chatService.search(query, kind, page, size));
  }

  /** 부를 때마다 관리 기록에 남는다 */
  @GetMapping("/rooms/{roomId}")
  public AdminChatRoomDetailResponse open(@PathVariable UUID roomId, @AuthenticationPrincipal Jwt jwt) {
    return chatService.open(roomId, adminAuthService.displayName(jwt.getSubject()));
  }

  /** 연 방에서 더 오래된 메시지를 이어서 받는다 */
  @GetMapping("/rooms/{roomId}/messages")
  @AdminAccess({AdminPermission.CHAT_VIEW, AdminPermission.SUPPORT, AdminPermission.CLUB_LEADER})
  public AdminChatMessagesResponse getMessages(@PathVariable UUID roomId, @RequestParam long beforeSeq,
      @RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin) {
    chatService.requireRoomAccess(roomId, admin);
    return chatService.getMessages(roomId, beforeSeq);
  }

  @GetMapping("/messages/{messageId}/files/{fileId}/content")
  @AdminAccess({AdminPermission.CHAT_VIEW, AdminPermission.SUPPORT, AdminPermission.CLUB_LEADER})
  public ResponseEntity<Resource> getFile(@PathVariable UUID messageId, @PathVariable UUID fileId,
      @RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin) {
    chatService.requireMessageAccess(messageId, admin);
    return fileDownload.respond(chatService.getFile(messageId, fileId), CacheControl.noStore());
  }

  @GetMapping("/members/{memberId}/rooms")
  public PagedModel<AdminMemberChatResponse> getMemberRooms(@PathVariable UUID memberId,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(chatService.getMemberRooms(memberId, page, size));
  }
}
