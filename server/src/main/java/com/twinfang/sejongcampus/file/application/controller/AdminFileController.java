package com.twinfang.sejongcampus.file.application.controller;

import com.twinfang.sejongcampus.admin.core.AdminArea;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.file.application.service.FileService;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** 학생이 지운 글에 남긴 사진과 파일 */
@RestController
@RequestMapping("/api/admin/files")
@RequiredArgsConstructor
public class AdminFileController {

  private final FileService fileService;
  private final FileDownload fileDownload;

  @GetMapping("/{id}/content")
  @AdminAccess({AdminArea.REPORT, AdminArea.MEMBER})
  public ResponseEntity<Resource> getKept(@PathVariable UUID id) {
    return fileDownload.respond(fileService.getKept(id), CacheControl.noStore());
  }
}
