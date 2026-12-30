package com.twinfang.sejongcampus.chat.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.chat.application.dto.response.ReportedMessageContextResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ReportedMessageResponse;
import com.twinfang.sejongcampus.chat.application.service.AdminChatReportService;
import com.twinfang.sejongcampus.community.application.dto.request.ReportHandleRequest;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.data.web.PagedModel;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/chat/reports")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.CHAT_REPORT)
public class AdminChatReportController {

  private final AdminChatReportService reportService;
  private final AdminAuthService adminAuthService;
  private final FileDownload fileDownload;

  @GetMapping
  public PagedModel<ReportedMessageResponse> getReports(
      @RequestParam(defaultValue = "true") boolean open,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(reportService.getReports(open, page, size));
  }

  /** 부를 때마다 관리 기록에 남는다 */
  @GetMapping("/{messageId}/context")
  public ReportedMessageContextResponse getContext(@PathVariable UUID messageId, @AuthenticationPrincipal Jwt jwt) {
    return reportService.getContext(messageId, adminName(jwt));
  }

  @PutMapping("/{messageId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handle(@PathVariable UUID messageId, @Valid @RequestBody ReportHandleRequest request, @AuthenticationPrincipal Jwt jwt) {
    reportService.handle(messageId, request.action(), adminName(jwt));
  }

  @GetMapping("/{messageId}/files/{fileId}/content")
  public ResponseEntity<Resource> getFile(@PathVariable UUID messageId, @PathVariable UUID fileId) {
    return fileDownload.respond(reportService.getFile(messageId, fileId), CacheControl.noStore());
  }

  private String adminName(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
