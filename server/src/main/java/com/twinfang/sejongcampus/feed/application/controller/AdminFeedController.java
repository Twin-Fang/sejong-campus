package com.twinfang.sejongcampus.feed.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.community.application.dto.request.ReportHandleRequest;
import com.twinfang.sejongcampus.feed.application.dto.response.ReportedFeedResponse;
import com.twinfang.sejongcampus.feed.application.service.AdminFeedService;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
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
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/feed/reports")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.FEED_REPORT)
public class AdminFeedController {

  private final AdminFeedService adminFeedService;
  private final FileDownload fileDownload;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public PagedModel<ReportedFeedResponse> getReports(
      @RequestParam(defaultValue = "true") boolean open,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(adminFeedService.getReports(open, page, size));
  }

  @PutMapping("/{target}/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handle(@PathVariable FeedTarget target, @PathVariable UUID id, @Valid @RequestBody ReportHandleRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    adminFeedService.handle(target, id, request.action(), adminAuthService.displayName(jwt.getSubject()));
  }

  @DeleteMapping("/{target}/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@PathVariable FeedTarget target, @PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    adminFeedService.delete(target, id, adminAuthService.displayName(jwt.getSubject()));
  }

  @GetMapping("/{target}/{id}/files/{fileId}/content")
  public ResponseEntity<Resource> getFile(@PathVariable FeedTarget target, @PathVariable UUID id, @PathVariable UUID fileId) {
    return fileDownload.respond(adminFeedService.getFile(target, id, fileId), CacheControl.noStore());
  }
}
