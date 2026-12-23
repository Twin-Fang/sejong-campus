package com.twinfang.sejongcampus.file.application.controller;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/files")
@RequiredArgsConstructor
public class FileController {

  private final FileService fileService;

  @PostMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @ResponseStatus(HttpStatus.CREATED)
  public FileResponse upload(@AuthenticationPrincipal Jwt jwt, @RequestParam FilePurpose purpose, @RequestParam MultipartFile file) {
    return fileService.upload(memberId(jwt), purpose, file);
  }

  @GetMapping("/public/{*path}")
  public ResponseEntity<Resource> getPublic(@PathVariable String path) {
    return respond(fileService.getPublic("public" + path), CacheControl.maxAge(Duration.ofDays(1)).cachePublic());
  }

  @GetMapping("/{id}/content")
  public ResponseEntity<Resource> getMine(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return respond(fileService.getMine(id, memberId(jwt)), CacheControl.noStore());
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    fileService.deleteUnused(id, memberId(jwt));
  }

  // 문서는 브라우저가 바로 열지 않고 원래 이름으로 내려받게 한다
  private ResponseEntity<Resource> respond(StoredFile file, CacheControl cacheControl) {
    ContentDisposition disposition = (file.getFileType().isImage() ? ContentDisposition.inline() : ContentDisposition.attachment())
        .filename(file.getOriginalName(), StandardCharsets.UTF_8).build();
    return ResponseEntity.ok()
        .contentType(MediaType.parseMediaType(file.getFileType().getContentType()))
        .cacheControl(cacheControl)
        .header(HttpHeaders.CONTENT_DISPOSITION, disposition.toString())
        .body(fileService.load(file));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
