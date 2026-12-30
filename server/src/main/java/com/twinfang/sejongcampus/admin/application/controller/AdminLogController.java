package com.twinfang.sejongcampus.admin.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.response.LogContentResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.LogFileResponse;
import com.twinfang.sejongcampus.admin.application.service.LogService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.LogSource;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import java.io.IOException;
import java.time.LocalDate;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/logs/{source}")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.LOG)
public class AdminLogController {

  private final LogService logService;

  @GetMapping
  public List<LogFileResponse> getFiles(@PathVariable LogSource source) throws IOException {
    return logService.getFiles(source);
  }

  @GetMapping("/{date}")
  public LogContentResponse getContent(@PathVariable LogSource source, @PathVariable LocalDate date) throws IOException {
    return logService.getContent(source, date);
  }

  @GetMapping("/{date}/download")
  public ResponseEntity<Resource> download(@PathVariable LogSource source, @PathVariable LocalDate date) {
    ContentDisposition disposition = ContentDisposition.attachment()
        .filename("%s-%s.log".formatted(source.getDirectory(), date)).build();
    return ResponseEntity.ok()
        .contentType(MediaType.TEXT_PLAIN)
        .cacheControl(CacheControl.noStore())
        .header(HttpHeaders.CONTENT_DISPOSITION, disposition.toString())
        .body(new FileSystemResource(logService.getFile(source, date)));
  }
}
