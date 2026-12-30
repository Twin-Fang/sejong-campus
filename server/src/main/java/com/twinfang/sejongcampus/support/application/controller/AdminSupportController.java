package com.twinfang.sejongcampus.support.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.chat.application.dto.request.ChatReadRequest;
import com.twinfang.sejongcampus.chat.application.dto.request.OfficialMessageRequest;
import com.twinfang.sejongcampus.support.application.dto.response.AdminSupportRoomResponse;
import com.twinfang.sejongcampus.support.application.service.SupportRoomService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 관리자가 학생 한 명에게 메시지를 보내고 답장을 본다 */
@RestController
@RequestMapping("/api/admin/support")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.SUPPORT)
public class AdminSupportController {

  private final SupportRoomService roomService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public PagedModel<AdminSupportRoomResponse> getRooms(@RequestParam(defaultValue = "false") boolean unread,
      @RequestParam(defaultValue = "0") @Min(0) int page, @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(roomService.getRooms(unread, page, size));
  }

  @GetMapping("/{memberId}")
  public AdminSupportRoomResponse getRoom(@PathVariable UUID memberId) {
    return roomService.getRoom(memberId);
  }

  /** 학생에게는 세종캠퍼스 이름으로 보인다 */
  @PostMapping("/{memberId}/messages")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void send(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID memberId, @Valid @RequestBody OfficialMessageRequest request) {
    roomService.send(memberId, request, adminAuthService.displayName(jwt.getSubject()));
  }

  /** 관리자 가운데 한 명이 읽으면 모두 읽은 것이 된다 */
  @PutMapping("/{memberId}/read")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void read(@PathVariable UUID memberId, @Valid @RequestBody ChatReadRequest request) {
    roomService.read(memberId, request.seq());
  }
}
