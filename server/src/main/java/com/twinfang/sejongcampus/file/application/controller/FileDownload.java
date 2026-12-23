package com.twinfang.sejongcampus.file.application.controller;

import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.nio.charset.StandardCharsets;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class FileDownload {

  private final FileService fileService;

  // 문서는 브라우저가 바로 열지 않고 원래 이름으로 내려받게 한다
  public ResponseEntity<Resource> respond(StoredFile file, CacheControl cacheControl) {
    ContentDisposition disposition = (file.getFileType().isImage() ? ContentDisposition.inline() : ContentDisposition.attachment())
        .filename(file.getOriginalName(), StandardCharsets.UTF_8).build();
    return ResponseEntity.ok()
        .contentType(MediaType.parseMediaType(file.getFileType().getContentType()))
        .cacheControl(cacheControl)
        .header(HttpHeaders.CONTENT_DISPOSITION, disposition.toString())
        .body(fileService.load(file));
  }
}
