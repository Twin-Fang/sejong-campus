package com.twinfang.sejongcampus.appadmin.application.controller;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.appadmin.infrastructure.config.AppAdminFilter;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.chat.application.dto.request.ChatReadRequest;
import com.twinfang.sejongcampus.chat.application.dto.request.OfficialMessageRequest;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatMessagesResponse;
import com.twinfang.sejongcampus.support.application.dto.response.AdminSupportRoomResponse;
import com.twinfang.sejongcampus.support.application.service.SupportRoomService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.data.web.PagedModel;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 등록한 학생이 앱에서 세종캠퍼스 이름으로 학생 한 명과 말한다 */
@RestController
@RequestMapping("/api/app-admin/support")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.SUPPORT)
public class AppAdminSupportController {

  private static final int PAGE_SIZE = 20;

  private final SupportRoomService roomService;
  private final FileDownload fileDownload;

  @GetMapping
  public PagedModel<AdminSupportRoomResponse> getRooms(@RequestParam(defaultValue = "false") boolean unread,
      @RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(roomService.getRooms(unread, page, PAGE_SIZE));
  }

  @GetMapping("/{memberId}")
  public AdminSupportRoomResponse getRoom(@PathVariable UUID memberId) {
    return roomService.getRoom(memberId);
  }

  /** beforeSeq보다 앞의 메시지. 없으면 가장 최근 것부터다 */
  @GetMapping("/{memberId}/messages")
  public AdminChatMessagesResponse getMessages(@PathVariable UUID memberId, @RequestParam(defaultValue = "" + Long.MAX_VALUE) long beforeSeq) {
    return roomService.getMessages(memberId, beforeSeq);
  }

  @GetMapping("/{memberId}/messages/{messageId}/files/{fileId}/content")
  public ResponseEntity<Resource> getFile(@PathVariable UUID memberId, @PathVariable UUID messageId, @PathVariable UUID fileId) {
    return fileDownload.respond(roomService.getFile(memberId, messageId, fileId), CacheControl.noStore());
  }

  @PostMapping("/{memberId}/messages")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void send(@PathVariable UUID memberId, @Valid @RequestBody OfficialMessageRequest request,
      @RequestAttribute(AppAdminFilter.ADMIN_NAME) String adminName) {
    roomService.send(memberId, request, adminName);
  }

  @PutMapping("/{memberId}/read")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void read(@PathVariable UUID memberId, @Valid @RequestBody ChatReadRequest request) {
    roomService.read(memberId, request.seq());
  }
}
